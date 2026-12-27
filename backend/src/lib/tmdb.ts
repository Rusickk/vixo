import type { Env, ImageProxyMode } from '../types/env';

const TMDB_BASE = 'https://api.themoviedb.org/3';
export const TMDB_IMAGE_HOST = 'image.tmdb.org/t/p';

export class TmdbError extends Error {
  constructor(
    public readonly status: number,
    message: string,
  ) {
    super(message);
  }
}

export interface ImageUrlContext {
  mode: ImageProxyMode;
  selfOrigin: string;
}

/** Dual image URLs so the client can toggle proxy ON/OFF instantly in settings. */
export interface ImagePair {
  proxy: string;
  direct: string;
}

export function createImageContext(env: Env, requestUrl: string): ImageUrlContext {
  const mode: ImageProxyMode = env.IMAGE_PROXY_MODE === 'self' ? 'self' : 'wsrv';
  const selfOrigin = new URL(requestUrl).origin;
  return { mode, selfOrigin };
}

export function tmdbImage(
  path: string | null | undefined,
  size: string,
  ctx?: ImageUrlContext,
): ImagePair | null {
  if (!path) return null;
  const cleanPath = path.startsWith('/') ? path : `/${path}`;
  const direct = `https://${TMDB_IMAGE_HOST}/${size}${cleanPath}`;
  const proxy =
    ctx?.mode === 'self'
      ? `${ctx.selfOrigin}/v1/img/${size}${cleanPath}`
      : `https://wsrv.nl/?url=${TMDB_IMAGE_HOST}/${size}${cleanPath}&output=webp&q=85`;

  return { proxy, direct };
}

export async function tmdbGet<T>(
  env: Env,
  path: string,
  params: Record<string, string | number | boolean | undefined> = {},
): Promise<T> {
  const token = env.TMDB_TOKEN?.trim();
  const apiKey = env.TMDB_API_KEY?.trim();

  if (!token && !apiKey) {
    throw new TmdbError(
      503,
      'TMDB credentials are not configured yet. Set TMDB_TOKEN or TMDB_API_KEY secret.',
    );
  }

  const url = new URL(`${TMDB_BASE}${path}`);
  for (const [k, v] of Object.entries(params)) {
    if (v !== undefined && v !== '') {
      url.searchParams.set(k, String(v));
    }
  }

  const headers: Record<string, string> = {
    Accept: 'application/json',
  };

  if (token) {
    headers.Authorization = `Bearer ${token}`;
  } else if (apiKey) {
    url.searchParams.set('api_key', apiKey);
  }

  const res = await fetch(url.toString(), {
    headers,
    signal: AbortSignal.timeout(8000),
  });
  if (!res.ok) {
    const body = await res.text().catch(() => '');
    throw new TmdbError(res.status, `TMDB ${res.status}: ${body.slice(0, 200)}`);
  }

  return (await res.json()) as T;
}
