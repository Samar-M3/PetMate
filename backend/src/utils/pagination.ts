import { Prisma } from "../generated/prisma/client.ts";

/**
 * Standardized pagination utilities for consistent API responses
 */

export interface PaginationParams {
  page?: number;
  limit?: number;
  cursor?: string;
}

export interface OffsetPaginatedResult<T> {
  items: T[];
  pagination: {
    page: number;
    limit: number;
    total: number;
    totalPages: number;
    hasMore: boolean;
    nextCursor?: string;
  };
}

export interface CursorPaginationParams {
  cursor?: string;
  limit?: number;
}

export interface CursorPaginatedResult<T> {
  items: T[];
  nextCursor?: string;
  hasMore: boolean;
}

/** Union type for both pagination styles */
export type PaginatedResult<T> = OffsetPaginatedResult<T> | CursorPaginatedResult<T>;

/**
 * Default pagination limits
 */
export const PaginationDefaults = {
  DEFAULT_LIMIT: 20,
  MAX_LIMIT: 100,
  DEFAULT_PAGE: 1,
};

/**
 * Validate and normalize pagination parameters
 */
export function normalizePagination(params: PaginationParams): {
  page: number;
  limit: number;
  skip: number;
} {
  const page = Math.max(1, Math.floor(params.page || PaginationDefaults.DEFAULT_PAGE));
  const limit = Math.min(
    Math.max(1, Math.floor(params.limit || PaginationDefaults.DEFAULT_LIMIT)),
    PaginationDefaults.MAX_LIMIT
  );
  const skip = (page - 1) * limit;

  return { page, limit, skip };
}

/**
 * Validate and normalize cursor pagination parameters
 */
export function normalizeCursorPagination(params: CursorPaginationParams): {
  limit: number;
  cursor?: string;
} {
  const limit = Math.min(
    Math.max(1, Math.floor(params.limit || PaginationDefaults.DEFAULT_LIMIT)),
    PaginationDefaults.MAX_LIMIT
  );

  return { limit, cursor: params.cursor };
}

/**
 * Build paginated result with metadata (offset-based)
 */
export function buildPaginatedResult<T>(
  items: T[],
  total: number,
  page: number,
  limit: number
): OffsetPaginatedResult<T> {
  const totalPages = Math.ceil(total / limit);
  const hasMore = page < totalPages;

  return {
    items,
    pagination: {
      page,
      limit,
      total,
      totalPages,
      hasMore,
      nextCursor: hasMore ? `${page + 1}` : undefined,
    },
  };
}

/**
 * Build cursor-based paginated result
 */
export function buildCursorPaginatedResult<T>(
  items: T[],
  limit: number,
  getCursor: (item: T) => string
): CursorPaginatedResult<T> {
  const hasMore = items.length > limit;
  const resultItems = hasMore ? items.slice(0, limit) : items;
  const nextCursor = hasMore && resultItems.length > 0 
    ? getCursor(resultItems[resultItems.length - 1]) 
    : undefined;

  return {
    items: resultItems,
    nextCursor,
    hasMore,
  };
}

/**
 * Prisma query helpers for pagination
 */
export const PrismaPagination = {
  /**
   * Apply offset-based pagination to Prisma query
   */
  applyOffsetPagination<T extends { skip?: number; take?: number }>(
    args: T,
    page: number,
    limit: number
  ): T {
    return {
      ...args,
      skip: (page - 1) * limit,
      take: limit,
    };
  },

  /**
   * Apply cursor-based pagination to Prisma query
   */
  applyCursorPagination<T extends { skip?: number; take?: number; cursor?: any }>(
    args: T,
    cursor?: string,
    limit?: number
  ): T {
    if (!cursor) {
      return { ...args, take: limit || PaginationDefaults.DEFAULT_LIMIT };
    }

    return {
      ...args,
      skip: 1,
      cursor: { id: cursor },
      take: (limit || PaginationDefaults.DEFAULT_LIMIT) + 1,
    };
  },

  /**
   * Execute paginated query with total count
   */
  async paginate<T, Args extends { where?: any }>(
    prisma: any,
    model: string,
    args: Args,
    page: number,
    limit: number
  ): Promise<OffsetPaginatedResult<T>> {
    const skip = (page - 1) * limit;
    
    const [items, total] = await Promise.all([
      prisma[model].findMany({
        ...args,
        skip,
        take: limit,
      }),
      prisma[model].count({ where: args.where }),
    ]);

    return buildPaginatedResult(items, total, page, limit);
  },

  /**
   * Execute cursor-paginated query
   */
  async cursorPaginate<T, Args extends Record<string, any>>(
    prisma: any,
    model: string,
    args: Args,
    cursor?: string,
    limit?: number,
    getCursor: (item: T) => string = (item: any) => item.id
  ): Promise<CursorPaginatedResult<T>> {
    const effectiveLimit = limit || PaginationDefaults.DEFAULT_LIMIT;
    
    const items = await prisma[model].findMany({
      ...args,
      ...(cursor ? { skip: 1, cursor: { id: cursor } } : {}),
      take: effectiveLimit + 1,
    });

    return buildCursorPaginatedResult(items, effectiveLimit, getCursor);
  },
};

/**
 * Query parameter parsing for REST APIs
 */
export function parsePaginationQuery(query: Record<string, any>): {
  page: number;
  limit: number;
  sortBy?: string;
  sortOrder?: "asc" | "desc";
} {
  return {
    page: Math.max(1, parseInt(query.page) || PaginationDefaults.DEFAULT_PAGE),
    limit: Math.min(
      Math.max(1, parseInt(query.limit) || PaginationDefaults.DEFAULT_LIMIT),
      PaginationDefaults.MAX_LIMIT
    ),
    sortBy: query.sortBy,
    sortOrder: query.sortOrder === "desc" ? "desc" : "asc",
  };
}

/**
 * Cursor pagination query parsing
 */
export function parseCursorPaginationQuery(query: Record<string, any>): {
  cursor?: string;
  limit: number;
} {
  return {
    cursor: query.cursor,
    limit: Math.min(
      Math.max(1, parseInt(query.limit) || PaginationDefaults.DEFAULT_LIMIT),
      PaginationDefaults.MAX_LIMIT
    ),
  };
}

/**
 * Create standardized pagination response headers
 */
export function setPaginationHeaders(
  res: any,
  pagination: OffsetPaginatedResult<any>["pagination"] | CursorPaginatedResult<any>
) {
  if ("total" in pagination) {
    // Offset pagination
    res.setHeader("X-Total-Count", pagination.total);
    res.setHeader("X-Page", pagination.page);
    res.setHeader("X-Per-Page", pagination.limit);
    res.setHeader("X-Total-Pages", pagination.totalPages);
    if (pagination.nextCursor) {
      res.setHeader("X-Next-Page", pagination.nextCursor);
    }
  } else {
    // Cursor pagination
    if (pagination.nextCursor) {
      res.setHeader("X-Next-Cursor", pagination.nextCursor);
    }
    res.setHeader("X-Has-More", pagination.hasMore);
  }
}

export default {
  normalizePagination,
  normalizeCursorPagination,
  buildPaginatedResult,
  buildCursorPaginatedResult,
  PrismaPagination,
  parsePaginationQuery,
  parseCursorPaginationQuery,
  setPaginationHeaders,
  PaginationDefaults,
};