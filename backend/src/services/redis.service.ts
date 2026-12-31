import { Redis } from "ioredis";
import env from "../config/env.ts";

/**
 * Redis Service - Centralized Redis connection and caching utilities
 * Provides connection management, caching helpers, and rate limiting
 */

// ============================================================================
// Connection Management
// ============================================================================

let redisClient: Redis | null = null;
let isRedisEnabled = false;

/**
 * Initialize Redis connection
 * Call this once during application startup
 */
export function initRedis(): Redis | null {
  if (redisClient) {
    return redisClient;
  }

  // Check if Redis is configured
  const hasRedisUrl = env.REDIS_URL && env.REDIS_URL.trim() !== "";
  const hasRedisHost = env.REDIS_HOST && env.REDIS_HOST.trim() !== "";

  if (!hasRedisUrl && !hasRedisHost) {
    console.warn("[Redis] No Redis configuration found. Caching disabled.");
    return null;
  }

  try {
    const redisOptions: Record<string, any> = {
      maxRetriesPerRequest: Number(env.REDIS_MAX_RETRIES_PER_REQUEST),
      enableOfflineQueue: env.REDIS_ENABLE_OFFLINE_QUEUE === "true",
      connectTimeout: Number(env.REDIS_CONNECT_TIMEOUT),
      commandTimeout: Number(env.REDIS_COMMAND_TIMEOUT),
      retryStrategy: (times: number) => {
        if (times > 3) {
          console.error("[Redis] Max retry attempts reached. Giving up.");
          return null; // Stop retrying
        }
        return Math.min(times * 200, 2000);
      },
      lazyConnect: true,
    };

    if (hasRedisUrl) {
      redisOptions.url = env.REDIS_URL;
    } else {
      redisOptions.host = env.REDIS_HOST;
      redisOptions.port = Number(env.REDIS_PORT);
      if (env.REDIS_PASSWORD) {
        redisOptions.password = env.REDIS_PASSWORD;
      }
      redisOptions.db = Number(env.REDIS_DB);
      if (env.REDIS_TLS === "true") {
        redisOptions.tls = {};
      }
    }

    const client = new Redis(redisOptions as any);
    redisClient = client;

    client.on("connect", () => {
      console.log("[Redis] Connected successfully");
      isRedisEnabled = true;
    });

    client.on("ready", () => {
      console.log("[Redis] Ready to accept commands");
    });

    client.on("error", (err: Error) => {
      console.error("[Redis] Connection error:", err.message);
      isRedisEnabled = false;
    });

    client.on("close", () => {
      console.warn("[Redis] Connection closed");
      isRedisEnabled = false;
    });

    client.on("reconnecting", () => {
      console.log("[Redis] Reconnecting...");
    });

    // Connect asynchronously
    client.connect().catch((err: Error) => {
      console.error("[Redis] Initial connection failed:", err.message);
      isRedisEnabled = false;
    });

    return redisClient;
  } catch (err) {
    console.error("[Redis] Failed to initialize:", err);
    return null;
  }
}

/**
 * Get the Redis client instance
 * Returns null if Redis is not configured or not connected
 */
export function getRedis(): Redis | null {
  return redisClient;
}

/**
 * Check if Redis is available and connected
 */
export function isRedisAvailable(): boolean {
  return isRedisEnabled && redisClient !== null && redisClient.status === "ready";
}

/**
 * Gracefully shutdown Redis connection
 */
export async function shutdownRedis(): Promise<void> {
  if (redisClient) {
    await redisClient.quit();
    redisClient = null;
    isRedisEnabled = false;
    console.log("[Redis] Connection closed gracefully");
  }
}

// ============================================================================
// Cache Key Builders
// ============================================================================

export const CacheKeys = {
  // Shop / Products
  categories: () => "cache:categories:tree",
  category: (id: string) => `cache:category:${id}`,
  productsList: (queryHash: string) => `cache:products:list:${queryHash}`,
  featuredProducts: (limit: number) => `cache:products:featured:${limit}`,
  newArrivals: (limit: number) => `cache:products:new:${limit}`,
  recommendedProducts: (limit: number) => `cache:products:recommended:${limit}`,
  product: (id: string) => `cache:product:${id}`,
  brands: () => "cache:products:brands",

  // Pets / Matching
  deckFeed: (userId: string, petId: string, filtersHash: string) =>
    `cache:deck:${userId}:${petId}:${filtersHash}`,
  publicPetProfile: (callerId: string, petId: string) => `cache:pet:public:${callerId}:${petId}`,
  userPets: (userId: string) => `cache:pets:user:${userId}`,
  incomingRequests: (userId: string, cursor?: string) =>
    `cache:requests:incoming:${userId}:${cursor || "first"}`,
  outgoingRequests: (userId: string, cursor?: string) =>
    `cache:requests:outgoing:${userId}:${cursor || "first"}`,
  userMatches: (userId: string) => `cache:matches:user:${userId}`,
  matchChat: (userId: string, matchId: string) => `cache:match:chat:${userId}:${matchId}`,

  // Users / Profiles
  userProfile: (userId: string) => `cache:profile:${userId}`,
  publicProfile: (userId: string) => `cache:profile:public:${userId}`,

  // Sellers / Shop
  sellerStore: (storeId: string) => `cache:seller:store:${storeId}`,
  sellerProducts: (storeId: string, queryHash: string) =>
    `cache:seller:products:${storeId}:${queryHash}`,
  sellerOrders: (storeId: string, queryHash: string) =>
    `cache:seller:orders:${storeId}:${queryHash}`,
  sellerDashboard: (storeId: string) => `cache:seller:dashboard:${storeId}`,

  // Events
  eventsList: (queryHash: string) => `cache:events:list:${queryHash}`,
  event: (id: string) => `cache:event:${id}`,

  // Veterinarians
  vetsList: (queryHash: string) => `cache:vets:list:${queryHash}`,
  vet: (id: string) => `cache:vet:${id}`,
  vetSlots: (vetId: string, date: string) => `cache:vet:slots:${vetId}:${date}`,

  // Appointments
  userAppointments: (userId: string, queryHash: string) =>
    `cache:appointments:user:${userId}:${queryHash}`,

  // Chat
  chatMediaUrls: (conversationId: string, publicIdsHash: string) =>
    `cache:chat:media:${conversationId}:${publicIdsHash}`,

  // Rate Limiting
  rateLimit: (key: string, window: string) => `ratelimit:${window}:${key}`,

  // Session / Auth
  userSession: (userId: string) => `session:user:${userId}`,
  firebaseToken: (firebaseUid: string) => `auth:firebase:${firebaseUid}`,
};

// ============================================================================
// Cache TTL Constants (in seconds)
// ============================================================================

export const CacheTTL = {
  // Very short - for frequently changing data
  VERY_SHORT: 30, // 30 seconds
  SHORT: 60, // 1 minute
  DEFAULT: 300, // 5 minutes
  MEDIUM: 600, // 10 minutes
  LONG: 1800, // 30 minutes
  VERY_LONG: 3600, // 1 hour
  DAY: 86400, // 24 hours

  // Specific use cases
  CATEGORIES: 3600, // 1 hour - categories change rarely
  PRODUCTS_LIST: 300, // 5 minutes - product listings
  FEATURED_PRODUCTS: 600, // 10 minutes
  PRODUCT_DETAIL: 600, // 10 minutes
  DECK_FEED: 120, // 2 minutes - matching feed
  PUBLIC_PET_PROFILE: 300, // 5 minutes
  USER_PROFILE: 600, // 10 minutes
  SELLER_DATA: 300, // 5 minutes
  EVENTS: 600, // 10 minutes
  VETS: 1800, // 30 minutes
  APPOINTMENTS: 300, // 5 minutes
  CHAT_MEDIA: 3600, // 1 hour - signed URLs
  RATE_LIMIT_WINDOW: 3600, // 1 hour
};

// ============================================================================
// Core Cache Operations
// ============================================================================

/**
 * Get cached value with automatic JSON parsing
 */
export async function getCache<T>(key: string): Promise<T | null> {
  if (!isRedisAvailable()) return null;

  try {
    const data = await redisClient!.get(key);
    if (!data) return null;
    return JSON.parse(data) as T;
  } catch (err) {
    console.error(`[Redis] GET error for key ${key}:`, err);
    return null;
  }
}

/**
 * Set cache value with automatic JSON serialization and TTL
 */
export async function setCache<T>(
  key: string,
  value: T,
  ttlSeconds: number = CacheTTL.DEFAULT
): Promise<boolean> {
  if (!isRedisAvailable()) return false;

  try {
    const serialized = JSON.stringify(value);
    await redisClient!.setex(key, ttlSeconds, serialized);
    return true;
  } catch (err) {
    console.error(`[Redis] SET error for key ${key}:`, err);
    return false;
  }
}

/**
 * Delete a cache key
 */
export async function deleteCache(key: string): Promise<boolean> {
  if (!isRedisAvailable()) return false;

  try {
    await redisClient!.del(key);
    return true;
  } catch (err) {
    console.error(`[Redis] DEL error for key ${key}:`, err);
    return false;
  }
}

/**
 * Delete multiple cache keys by pattern
 */
export async function deleteCacheByPattern(pattern: string): Promise<number> {
  if (!isRedisAvailable()) return 0;

  try {
    let deletedCount = 0;
    const scanner = redisClient!.scanStream({
      match: pattern,
      count: 100,
    });

    for await (const keys of scanner) {
      if (keys.length > 0) {
        deletedCount += await redisClient!.del(...keys);
      }
    }
    return deletedCount;
  } catch (err) {
    console.error(`[Redis] Pattern delete error for ${pattern}:`, err);
    return 0;
  }
}

/**
 * Check if key exists
 */
export async function existsCache(key: string): Promise<boolean> {
  if (!isRedisAvailable()) return false;

  try {
    return (await redisClient!.exists(key)) === 1;
  } catch (err) {
    console.error(`[Redis] EXISTS error for key ${key}:`, err);
    return false;
  }
}

/**
 * Get TTL for a key
 */
export async function getCacheTTL(key: string): Promise<number> {
  if (!isRedisAvailable()) return -2;

  try {
    return await redisClient!.ttl(key);
  } catch (err) {
    console.error(`[Redis] TTL error for key ${key}:`, err);
    return -2;
  }
}

// ============================================================================
// High-Level Cache Helpers
// ============================================================================

/**
 * Get or set cache with a fallback function (cache-aside pattern)
 */
export async function getOrSetCache<T>(
  key: string,
  fetcher: () => Promise<T>,
  ttlSeconds: number = CacheTTL.DEFAULT
): Promise<T> {
  // Try cache first
  const cached = await getCache<T>(key);
  if (cached !== null) {
    return cached;
  }

  // Fetch fresh data
  const fresh = await fetcher();

  // Store in cache (fire and forget)
  setCache(key, fresh, ttlSeconds).catch(() => {});

  return fresh;
}

/**
 * Invalidate cache for a specific entity and related keys
 */
export async function invalidateEntityCache(entityType: string, entityId: string): Promise<void> {
  const patterns = [
    `${entityType}:${entityId}*`,
    `*${entityType}:${entityId}*`,
    `cache:*:${entityId}*`,
  ];

  await Promise.all(patterns.map((p) => deleteCacheByPattern(p)));
}

/**
 * Invalidate all cache for a user
 */
export async function invalidateUserCache(userId: string): Promise<void> {
  const patterns = [
    `cache:*:user:${userId}*`,
    `cache:*:${userId}*`,
    `session:user:${userId}*`,
    `auth:firebase:*${userId}*`,
  ];

  await Promise.all(patterns.map((p) => deleteCacheByPattern(p)));
}

// ============================================================================
// Rate Limiting (Redis-backed, replaces in-memory)
// ============================================================================

export interface RateLimitResult {
  allowed: boolean;
  remaining: number;
  resetAt: number;
  total: number;
}

/**
 * Check and increment rate limit using sliding window
 */
export async function checkRateLimit(
  key: string,
  maxRequests: number,
  windowSeconds: number
): Promise<RateLimitResult> {
  if (!isRedisAvailable()) {
    // Fallback: allow if Redis unavailable
    return {
      allowed: true,
      remaining: maxRequests,
      resetAt: Date.now() + windowSeconds * 1000,
      total: maxRequests,
    };
  }

  const redisKey = CacheKeys.rateLimit(key, `${windowSeconds}s`);
  const now = Date.now();
  const windowStart = now - windowSeconds * 1000;

  try {
    const multi = redisClient!.multi();

    // Remove expired entries
    multi.zremrangebyscore(redisKey, 0, windowStart);

    // Count current requests
    multi.zcard(redisKey);

    // Add current request
    multi.zadd(redisKey, now, `${now}-${Math.random()}`);

    // Set expiry
    multi.expire(redisKey, windowSeconds + 1);

    const results = await multi.exec();

    const currentCount = (results?.[1]?.[1] as number) || 0;
    const allowed = currentCount < maxRequests;
    const remaining = Math.max(0, maxRequests - currentCount - 1);

    return {
      allowed,
      remaining,
      resetAt: now + windowSeconds * 1000,
      total: maxRequests,
    };
  } catch (err) {
    console.error(`[Redis] Rate limit error for ${key}:`, err);
    // Fail open - allow request if Redis fails
    return {
      allowed: true,
      remaining: maxRequests,
      resetAt: now + windowSeconds * 1000,
      total: maxRequests,
    };
  }
}

/**
 * Get current rate limit status without incrementing
 */
export async function getRateLimitStatus(
  key: string,
  maxRequests: number,
  windowSeconds: number
): Promise<RateLimitResult> {
  if (!isRedisAvailable()) {
    return {
      allowed: true,
      remaining: maxRequests,
      resetAt: Date.now() + windowSeconds * 1000,
      total: maxRequests,
    };
  }

  const redisKey = CacheKeys.rateLimit(key, `${windowSeconds}s`);
  const now = Date.now();
  const windowStart = now - windowSeconds * 1000;

  try {
    await redisClient!.zremrangebyscore(redisKey, 0, windowStart);
    const currentCount = await redisClient!.zcard(redisKey);

    return {
      allowed: currentCount < maxRequests,
      remaining: Math.max(0, maxRequests - currentCount),
      resetAt: now + windowSeconds * 1000,
      total: maxRequests,
    };
  } catch (err) {
    console.error(`[Redis] Rate limit status error for ${key}:`, err);
    return {
      allowed: true,
      remaining: maxRequests,
      resetAt: now + windowSeconds * 1000,
      total: maxRequests,
    };
  }
}

// ============================================================================
// Cache Invalidation Helpers for Specific Domains
// ============================================================================

export const CacheInvalidation = {
  // Shop / Products
  async onProductChange(productId: string, storeId?: string): Promise<void> {
    await Promise.all([
      deleteCache(CacheKeys.product(productId)),
      deleteCacheByPattern(`cache:products:list:*`),
      deleteCacheByPattern(`cache:products:featured:*`),
      deleteCacheByPattern(`cache:products:new:*`),
      deleteCacheByPattern(`cache:products:recommended:*`),
      deleteCache(CacheKeys.brands()),
      ...(storeId
        ? [
            deleteCacheByPattern(`cache:seller:products:${storeId}:*`),
            deleteCache(CacheKeys.sellerDashboard(storeId)),
          ]
        : []),
    ]);
  },

  async onCategoryChange(categoryId?: string): Promise<void> {
    await Promise.all([
      deleteCache(CacheKeys.categories()),
      ...(categoryId ? [deleteCache(CacheKeys.category(categoryId))] : []),
      deleteCacheByPattern(`cache:products:list:*`),
    ]);
  },

  // Pets / Matching
  async onPetChange(userId: string, petId: string): Promise<void> {
    await Promise.all([
      deleteCache(CacheKeys.userPets(userId)),
      deleteCache(CacheKeys.publicPetProfile(userId, petId)),
      deleteCacheByPattern(`cache:deck:${userId}:*`),
      deleteCacheByPattern(`cache:pet:public:*:${petId}`),
    ]);
  },

  async onSwipeOrMatch(userId: string, petId: string): Promise<void> {
    await Promise.all([
      deleteCacheByPattern(`cache:deck:${userId}:*`),
      deleteCache(CacheKeys.userMatches(userId)),
      deleteCache(CacheKeys.incomingRequests(userId)),
      deleteCache(CacheKeys.outgoingRequests(userId)),
    ]);
  },

  async onRequestChange(userId: string): Promise<void> {
    await Promise.all([
      deleteCache(CacheKeys.incomingRequests(userId)),
      deleteCache(CacheKeys.outgoingRequests(userId)),
      deleteCache(CacheKeys.userMatches(userId)),
    ]);
  },

  // Users
  async onUserProfileChange(userId: string): Promise<void> {
    await Promise.all([
      deleteCache(CacheKeys.userProfile(userId)),
      deleteCache(CacheKeys.publicProfile(userId)),
    ]);
  },

  // Sellers
  async onSellerStoreChange(storeId: string): Promise<void> {
    await Promise.all([
      deleteCache(CacheKeys.sellerStore(storeId)),
      deleteCacheByPattern(`cache:seller:products:${storeId}:*`),
      deleteCacheByPattern(`cache:seller:orders:${storeId}:*`),
      deleteCache(CacheKeys.sellerDashboard(storeId)),
    ]);
  },

  // Events
  async onEventChange(eventId?: string): Promise<void> {
    await Promise.all([
      deleteCacheByPattern(`cache:events:list:*`),
      ...(eventId ? [deleteCache(CacheKeys.event(eventId))] : []),
    ]);
  },

  // Veterinarians
  async onVetChange(vetId?: string): Promise<void> {
    await Promise.all([
      deleteCacheByPattern(`cache:vets:list:*`),
      ...(vetId ? [deleteCache(CacheKeys.vet(vetId))] : []),
    ]);
  },

  async onVetSlotsChange(vetId: string, date: string): Promise<void> {
    await deleteCache(CacheKeys.vetSlots(vetId, date));
  },

  // Appointments
  async onAppointmentChange(userId: string): Promise<void> {
    await deleteCacheByPattern(`cache:appointments:user:${userId}:*`);
  },

  // Chat
  async onChatMediaChange(conversationId: string): Promise<void> {
    await deleteCacheByPattern(`cache:chat:media:${conversationId}:*`);
  },
};

// ============================================================================
// Health Check
// ============================================================================

export async function redisHealthCheck(): Promise<{
  status: "UP" | "DOWN" | "DEGRADED";
  latencyMs?: number;
  connected: boolean;
  details?: string;
}> {
  if (!redisClient) {
    return { status: "DOWN", connected: false, details: "Not initialized" };
  }

  if (redisClient.status !== "ready") {
    return {
      status: "DEGRADED",
      connected: false,
      details: `Status: ${redisClient.status}`,
    };
  }

  try {
    const start = Date.now();
    await redisClient.ping();
    const latencyMs = Date.now() - start;

    return {
      status: latencyMs > 100 ? "DEGRADED" : "UP",
      latencyMs,
      connected: true,
    };
  } catch (err) {
    return {
      status: "DOWN",
      connected: false,
      details: err instanceof Error ? err.message : "Unknown error",
    };
  }
}

// Initialize on module load
initRedis();

export default {
  initRedis,
  getRedis,
  isRedisAvailable,
  shutdownRedis,
  getCache,
  setCache,
  deleteCache,
  deleteCacheByPattern,
  existsCache,
  getCacheTTL,
  getOrSetCache,
  invalidateEntityCache,
  invalidateUserCache,
  checkRateLimit,
  getRateLimitStatus,
  CacheKeys,
  CacheTTL,
  CacheInvalidation,
  redisHealthCheck,
};