import type { Context } from 'hono';

/**
 * Builds a canonical cache URL using ONLY whitelisted query parameters.
 * Prevents cache-busting attacks like `/v1/home?rand=999999` from bypassing Edge cache
 * and flooding TMDB.
 */
const CACHE_SCHEMA_VERSION = 'v14';

function buildCanonicalCacheUrl(rawUrl: string, allowedParams: string[]): string {
  const parsed = new URL(rawUrl);
  const canonical = new URL(`${parsed.origin}${parsed.pathname}`);
  canonical.searchParams.set('_cv', CACHE_SCHEMA_VERSION);
  const sorted = [...allowedParams].sort();
  for (const key of sorted) {
    const val = parsed.searchParams.get(key);
    if (val !== null && val !== '') {
      canonical.searchParams.set(key, val.trim().toLowerCase());
    }
  }
  return canonical.toString();
}

/**
 * Edge cache helper backed by Cloudflare's Cache API (caches.default).
 */
export async function withEdgeCache<T>(
  c: Context,
  ttlSeconds: number,
  allowedParams: string[],
  producer: () => Promise<T>,
): Promise<Response> {
  const cache = caches.default;
  const canonicalUrl = buildCanonicalCacheUrl(c.req.url, allowedParams);
  const cacheKey = new Request(canonicalUrl, { method: 'GET' });

  const cached = await cache.match(cacheKey);
  if (cached) {
    return cached;
  }

  const data = await producer();
  const baseHeaders = {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': `public, max-age=${ttlSeconds}, s-maxage=${ttlSeconds}`,
    'Access-Control-Allow-Origin': '*',
    'X-Content-Type-Options': 'nosniff',
    'X-Robots-Tag': 'noindex, nofollow',
    'Referrer-Policy': 'no-referrer',
  };

  const body = JSON.stringify(data);
  const response = new Response(body, {
    status: 200,
    headers: { ...baseHeaders, 'X-Vixo-Cache': 'MISS' },
  });

  const toCache = new Response(body, {
    status: 200,
    headers: { ...baseHeaders, 'X-Vixo-Cache': 'HIT' },
  });
  c.executionCtx.waitUntil(cache.put(cacheKey, toCache));

  return response;
}
