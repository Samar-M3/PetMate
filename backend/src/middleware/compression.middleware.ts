import { Request, Response, NextFunction } from "express";
import { createBrotliCompress, createGzip } from "node:zlib";
import { constants } from "node:zlib";

/**
 * Compression middleware with Brotli support (better compression ratio than gzip)
 * Falls back to gzip for clients that don't support Brotli
 */

// Check if client accepts Brotli
function acceptsBrotli(req: Request): boolean {
  const acceptEncoding = req.headers["accept-encoding"] || "";
  return acceptEncoding.includes("br");
}

// Check if client accepts gzip
function acceptsGzip(req: Request): boolean {
  const acceptEncoding = req.headers["accept-encoding"] || "";
  return acceptEncoding.includes("gzip");
}

// Brotli compression options (quality 4 is good balance of speed/compression)
const BROTLI_OPTIONS = {
  params: {
    [constants.BROTLI_PARAM_QUALITY]: 4, // 0-11, 4 is fast with good ratio
    [constants.BROTLI_PARAM_LGWIN]: 22, // Window size
  },
};

// Gzip compression options
const GZIP_OPTIONS = {
  level: 6, // 1-9, 6 is good balance
  memLevel: 8,
};

/**
 * Create compression middleware
 * @param options - Configuration options
 */
export function createCompressionMiddleware(options: {
  /** Minimum response size to compress (bytes) */
  threshold?: number;
  /** Paths to exclude from compression */
  excludePaths?: string[];
  /** Custom filter function */
  filter?: (req: Request, res: Response) => boolean;
} = {}) {
  const {
    threshold = 1024, // 1KB minimum
    excludePaths = ["/health", "/api/health", "/api/v1/health", "/api/uploads", "/api/v1/uploads"],
    filter = () => true,
  } = options;

  // Ensure filter always returns boolean
  const safeFilter = (req: Request, res: Response): boolean => {
    const result = filter(req, res);
    return result === true;
  };

  return (req: Request, res: Response, next: NextFunction) => {
    // Skip excluded paths
    if (excludePaths.some((path) => req.path.startsWith(path))) {
      return next();
    }

    // Skip if custom filter returns false
    const filterResult = safeFilter(req, res);
    if (!filterResult) {
      return next();
    }

    // Skip non-compressible content types
    const contentType = res.getHeader("Content-Type");
    if (contentType && !isCompressible(contentType.toString())) {
      return next();
    }

    // Store original methods
    const originalSend = res.send.bind(res);
    const originalJson = res.json.bind(res);

    // Compress response
    let responseBody: string | Buffer = "";
    let responseHeaders: Record<string, string> = {};

    const compressAndSend = (body: string | object, statusCode: number): Response => {
      responseBody = typeof body === "string" ? body : JSON.stringify(body);
      responseHeaders = res.getHeaders() as Record<string, string>;

      // Don't compress small responses
      if (Buffer.byteLength(responseBody) < threshold) {
        return originalSend(responseBody);
      }

      // Determine compression method
      const useBrotli = acceptsBrotli(req);
      const useGzip = !useBrotli && acceptsGzip(req);

      if (!useBrotli && !useGzip) {
        return originalSend(responseBody);
      }

      // For async compression, we need to handle it differently
      // Use a promise-based approach
      const doCompress = async (): Promise<Response> => {
        try {
          let compressed: Buffer;
          let encoding: string;

          if (useBrotli) {
            compressed = await brotliCompress(responseBody);
            encoding = "br";
          } else {
            compressed = await gzipCompress(responseBody);
            encoding = "gzip";
          }

          // Only use compression if it actually reduces size
          if (compressed.length >= responseBody.length) {
            return originalSend(responseBody);
          }

          // Set compression headers
          res.setHeader("Content-Encoding", encoding);
          res.setHeader("Content-Length", compressed.length);
          res.setHeader("Vary", "Accept-Encoding");

          return res.status(statusCode).send(compressed);
        } catch (err) {
          console.error("[Compression] Error:", err);
          return originalSend(responseBody);
        }
      };

      // Run async compression
      doCompress().catch((err) => {
        console.error("[Compression] Async error:", err);
        originalSend(responseBody);
      });
      
      // Return a response immediately (the actual compressed response will be sent async)
      return res;
    };

    res.send = function (body: string): Response {
      return compressAndSend(body, res.statusCode);
    };

    res.json = function (body: object): Response {
      return compressAndSend(body, res.statusCode);
    };

    next();
  };
}

/**
 * Check if content type is compressible
 */
function isCompressible(contentType: string): boolean {
  const compressibleTypes = [
    "application/json",
    "application/javascript",
    "application/xml",
    "application/xhtml+xml",
    "text/html",
    "text/css",
    "text/plain",
    "text/xml",
    "text/javascript",
    "application/geo+json",
    "application/ld+json",
    "application/manifest+json",
    "application/x-web-app-manifest+json",
  ];

  const type = contentType.split(";")[0].trim().toLowerCase();
  return compressibleTypes.some((ct) => type === ct || type.startsWith(ct.split("/")[0] + "/"));
}

/**
 * Compress data using Brotli
 */
function brotliCompress(data: string | Buffer): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    const compressor = createBrotliCompress(BROTLI_OPTIONS);
    const chunks: Buffer[] = [];

    compressor.on("data", (chunk: Buffer) => chunks.push(chunk));
    compressor.on("end", () => resolve(Buffer.concat(chunks)));
    compressor.on("error", reject);

    compressor.end(data);
  });
}

/**
 * Compress data using Gzip
 */
function gzipCompress(data: string | Buffer): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    const compressor = createGzip(GZIP_OPTIONS);
    const chunks: Buffer[] = [];

    compressor.on("data", (chunk: Buffer) => chunks.push(chunk));
    compressor.on("end", () => resolve(Buffer.concat(chunks)));
    compressor.on("error", reject);

    compressor.end(data);
  });
}

/**
 * Pre-configured compression middleware for different use cases
 */
export const compressionMiddleware = {
  // Standard compression for API responses
  api: createCompressionMiddleware({
    threshold: 512, // 512 bytes for API
    excludePaths: ["/health", "/api/health", "/api/v1/health"],
  }),

  // Aggressive compression for static assets (if serving via Express)
  static: createCompressionMiddleware({
    threshold: 1024,
    filter: (req, res) => {
      const contentType = res.getHeader("Content-Type");
      return contentType ? isCompressible(contentType.toString()) : false;
    },
  }),

  // Minimal compression for health checks
  health: createCompressionMiddleware({
    excludePaths: ["/health", "/api/health", "/api/v1/health", "/api/uploads", "/api/v1/uploads"],
    threshold: 0,
  }),
};

/**
 * Helper to add Brotli-specific headers for static assets
 */
export function addStaticCompressionHeaders(res: Response, isBrotliSupported: boolean) {
  if (isBrotliSupported) {
    res.setHeader("Content-Encoding", "br");
    res.setHeader("Vary", "Accept-Encoding");
  } else {
    res.setHeader("Content-Encoding", "gzip");
    res.setHeader("Vary", "Accept-Encoding");
  }
}

// Export for testing
export { isCompressible, brotliCompress, gzipCompress };