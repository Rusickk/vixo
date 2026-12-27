import type { Context, Next } from 'hono';

interface Bucket {
  count: number;
  resetAt: number;
}

/**
 * Lightweight in-isolate per-IP sliding/fixed window rate limiter.
 * Uses Cloudflare's trusted CF-Connecting-IP header (cannot be spoofed by clients).
 * Zero D1/KV reads — costs 0 quota.
 */
const buckets = new Map<string, Bucket>();
let lastPrune = 0;

function pruneExpired(now: number) {
  if (now - lastPrune < 30_000 && buckets.size < 2000) return;
  lastPrune = now;
  for (const [key, b] of buckets) {
    if (b.resetAt <= now) {
      buckets.delete(key);
    }
  }
}

export function rateLimit(options: {
  keyPrefix: string;
  maxRequests: number;
  windowMs: number;
}) {
  return async (c: Context, next: Next) => {
    const ip =
      c.req.header('CF-Connecting-IP') ??
      c.req.header('X-Forwarded-For')?.split(',')[0]?.trim() ??
      'unknown';

    const now = Date.now();
    pruneExpired(now);

    const bucketKey = `${options.keyPrefix}:${ip}`;
    let bucket = buckets.get(bucketKey);

    if (!bucket || bucket.resetAt <= now) {
      bucket = { count: 0, resetAt: now + options.windowMs };
      buckets.set(bucketKey, bucket);
    }

    bucket.count += 1;

    const remaining = Math.max(0, options.maxRequests - bucket.count);
    const retryAfterSec = Math.max(1, Math.ceil((bucket.resetAt - now) / 1000));

    c.header('X-RateLimit-Limit', String(options.maxRequests));
    c.header('X-RateLimit-Remaining', String(remaining));

    if (bucket.count > options.maxRequests) {
      c.header('Retry-After', String(retryAfterSec));
      return c.json(
        { error: 'Too many requests. Please slow down.', retry_after: retryAfterSec },
        429,
      );
    }

    await next();
  };
}
