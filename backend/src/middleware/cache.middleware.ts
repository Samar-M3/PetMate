import { Request, Response, NextFunction } from "express";
import { getCache, setCache, isRedisAvailable, CacheTTL } from "../services/redis.service.ts";

/**
 * Cache middleware options
 */
export interface CacheMiddlewareOptions {
  /** Cache TTL in seconds */
  ttl?: number;
  /** Custom key generator function */
  keyGenerator?: (req: Request) => string;
  /** Condition to skip caching */
  skip?: (req: Request, res: Response) => boolean;
  /** Cache only successful responses (2xx) */
  onlySuccess?: boolean;
  /** Headers to exclude from cached response */
  excludeHeaders?: string[];
}

/**
 * Default key generator - uses method + path + query
 */
function defaultKeyGenerator(req: Request): string {
  const queryStr = Object.keys(req.query).length
    ? "?" + new URLSearchParams(req.query as Record<string, string>).toString()
    : "";
  return `cache:http:${req.method}:${req.path}${queryStr}`;
}

/**
 * Create cache middleware
 */
export function createCacheMiddleware(options: CacheMiddlewareOptions = {}) {
  const {
    ttl = CacheTTL.DEFAULT,
    keyGenerator = defaultKeyGenerator,
    skip,
    onlySuccess = true,
    excludeHeaders = ["set-cookie", "cookie", "authorization", "x-request-id"],
  } = options;

  return async (req: Request, res: Response, next: NextFunction) => {
    // Skip if Redis not available
    if (!isRedisAvailable()) {
      return next();
    }

    // Skip if condition matches
    if (skip && skip(req, res)) {
      return next();
    }

    // Only cache GET and HEAD requests by default
    if (!["GET", "HEAD"].includes(req.method)) {
      return next();
    }

    const cacheKey = keyGenerator(req);

    try {
      // Try to get cached response
      const cached = await getCache<{
        statusCode: number;
        headers: Record<string, string>;
        body: string;
      }>(cacheKey);

      if (cached) {
        // Set cached headers
        Object.entries(cached.headers).forEach(([key, value]) => {
          if (!excludeHeaders.includes(key.toLowerCase())) {
            res.setHeader(key, value);
          }
        });

        // Add cache hit header
        res.setHeader("X-Cache", "HIT");
        res.setHeader("X-Cache-Key", cacheKey);

        return res.status(cached.statusCode).send(cached.body);
      }

      // Cache miss - capture response
      const originalSend = res.send;
      const originalJson = res.json;

      let responseBody: string;
      let responseHeaders: Record<string, string> = {};

      const captureResponse = (body: string | object, statusCode: number) => {
        responseBody = typeof body === "string" ? body : JSON.stringify(body);
        responseHeaders = res.getHeaders() as Record<string, string>;

        // Only cache successful responses
        if (!onlySuccess || (statusCode >= 200 && statusCode < 300)) {
          setCache(
            cacheKey,
            {
              statusCode,
              headers: responseHeaders,
              body: responseBody,
            },
            ttl
          ).catch(() => {}); // Fire and forget
        }
      };

      res.send = function (body: string): Response {
        captureResponse(body, res.statusCode);
        return originalSend.call(this, body);
      };

      res.json = function (body: object): Response {
        captureResponse(body, res.statusCode);
        return originalJson.call(this, body);
      };

      // Add cache miss header
      res.setHeader("X-Cache", "MISS");
      res.setHeader("X-Cache-Key", cacheKey);

      next();
    } catch (err) {
      // On any error, skip caching and continue
      console.error("[Cache Middleware] Error:", err);
      next();
    }
  };
}

/**
 * Pre-configured cache middlewares for common use cases
 */
export const cacheMiddlewares = {
  // Short cache for frequently changing data (30s)
  short: createCacheMiddleware({ ttl: CacheTTL.SHORT }),

  // Default cache (5 min)
  default: createCacheMiddleware({ ttl: CacheTTL.DEFAULT }),

  // Medium cache for semi-static data (10 min)
  medium: createCacheMiddleware({ ttl: CacheTTL.MEDIUM }),

  // Long cache for rarely changing data (30 min)
  long: createCacheMiddleware({ ttl: CacheTTL.LONG }),

  // Very long cache for static data (1 hour)
  veryLong: createCacheMiddleware({ ttl: CacheTTL.VERY_LONG }),

  // Categories cache (1 hour)
  categories: createCacheMiddleware({
    ttl: CacheTTL.CATEGORIES,
    keyGenerator: (req) => `cache:http:categories:${req.path}${req.url.includes("?") ? "?" + req.url.split("?")[1] : ""}`,
  }),

  // Products list cache (5 min)
  products: createCacheMiddleware({
    ttl: CacheTTL.PRODUCTS_LIST,
    keyGenerator: (req) => {
      const queryStr = req.url.includes("?") ? "?" + req.url.split("?")[1] : "";
      return `cache:http:products${req.path}${queryStr}`;
    },
  }),

  // Product detail cache (10 min)
  productDetail: createCacheMiddleware({
    ttl: CacheTTL.PRODUCT_DETAIL,
    keyGenerator: (req) => `cache:http:product:${req.params.id || req.path.split("/").pop()}`,
  }),

  // Deck feed cache (2 min) - user-specific
  deckFeed: createCacheMiddleware({
    ttl: CacheTTL.DECK_FEED,
    keyGenerator: (req) => {
      const userId = (req as any).user?.id || "anonymous";
      const petId = req.params.petId || req.query.petId || "default";
      const queryStr = req.url.includes("?") ? "?" + req.url.split("?")[1] : "";
      return `cache:http:deck:${userId}:${petId}${queryStr}`;
    },
    skip: (req) => !req.path.includes("/deck") && !req.path.includes("/feed"),
  }),

  // Public pet profile cache (5 min)
  publicPetProfile: createCacheMiddleware({
    ttl: CacheTTL.PUBLIC_PET_PROFILE,
    keyGenerator: (req) => {
      const callerId = (req as any).user?.id || "anonymous";
      const petId = req.params.petId || req.params.id || req.path.split("/").pop() || "";
      return `cache:http:pet:public:${callerId}:${petId}`;
    },
  }),

  // User profile cache (10 min)
  userProfile: createCacheMiddleware({
    ttl: CacheTTL.USER_PROFILE,
    keyGenerator: (req) => {
      const userId = req.params.userId || req.params.id || (req as any).user?.id || "anonymous";
      return `cache:http:profile:${userId}`;
    },
  }),

  // Seller data cache (5 min)
  seller: createCacheMiddleware({
    ttl: CacheTTL.SELLER_DATA,
    keyGenerator: (req) => {
      const storeId = req.params.storeId || req.params.id || "";
      const queryStr = req.url.includes("?") ? "?" + req.url.split("?")[1] : "";
      return `cache:http:seller:${storeId}${queryStr}`;
    },
  }),

  // Events cache (10 min)
  events: createCacheMiddleware({
    ttl: CacheTTL.EVENTS,
    keyGenerator: (req) => `cache:http:events${req.url}`,
  }),

  // Veterinarians cache (30 min)
  vets: createCacheMiddleware({
    ttl: CacheTTL.VETS,
    keyGenerator: (req) => `cache:http:vets${req.url}`,
  }),

  // Appointments cache (5 min)
  appointments: createCacheMiddleware({
    ttl: CacheTTL.APPOINTMENTS,
    keyGenerator: (req) => {
      const userId = (req as any).user?.id || "anonymous";
      return `cache:http:appointments:${userId}${req.url}`;
    },
  }),

  // No cache - for endpoints that should never be cached
  noCache: createCacheMiddleware({
    skip: () => true,
  }),
};

/**
 * Manual cache control headers helper
 */
export function setCacheHeaders(res: Response, options: {
  maxAge?: number;
  sMaxAge?: number;
  staleWhileRevalidate?: number;
  staleIfError?: number;
  mustRevalidate?: boolean;
  noStore?: boolean;
  private?: boolean;
} = {}) {
  const {
    maxAge,
    sMaxAge,
    staleWhileRevalidate,
    staleIfError,
    mustRevalidate,
    noStore,
    private: isPrivate,
  } = options;

  if (noStore) {
    res.setHeader("Cache-Control", "no-store, no-cache, must-revalidate, proxy-revalidate");
    res.setHeader("Pragma", "no-cache");
    res.setHeader("Expires", "0");
    return;
  }

  const directives: string[] = [];

  if (isPrivate) {
    directives.push("private");
  } else {
    directives.push("public");
  }

  if (maxAge !== undefined) {
    directives.push(`max-age=${maxAge}`);
  }

  if (sMaxAge !== undefined) {
    directives.push(`s-maxage=${sMaxAge}`);
  }

  if (staleWhileRevalidate !== undefined) {
    directives.push(`stale-while-revalidate=${staleWhileRevalidate}`);
  }

  if (staleIfError !== undefined) {
    directives.push(`stale-if-error=${staleIfError}`);
  }

  if (mustRevalidate) {
    directives.push("must-revalidate");
  }

  res.setHeader("Cache-Control", directives.join(", "));
}

/**
 * ETag support for conditional requests
 */
export function etagMiddleware(req: Request, res: Response, next: NextFunction) {
  const originalSend = res.send;

  res.send = function (body: string): Response {
    // Generate ETag for JSON responses
    const contentType = res.getHeader("Content-Type");
    if (contentType && contentType.toString().includes("application/json")) {
      try {
        const etag = `W/"${Buffer.from(body).toString("base64").slice(0, 27)}"`;
        res.setHeader("ETag", etag);

        // Check If-None-Match
        const ifNoneMatch = req.headers["if-none-match"];
        if (ifNoneMatch && ifNoneMatch === etag) {
          return res.status(304).end();
        }
      } catch {
        // Ignore ETag generation errors
      }
    }
    return originalSend.call(this, body);
  };

  next();
}

export default createCacheMiddleware;