import type { MediaType } from '../types/env';

/**
 * Fetches live IMDb rating via public Cinemeta endpoint (0 keys, Cloudflare-backed).
 * Fails silently to null on timeout so title responses are never blocked.
 */
export async function fetchImdbRating(
  type: MediaType,
  imdbId: string | null | undefined,
): Promise<number | null> {
  if (!imdbId || !imdbId.startsWith('tt')) return null;

  const kind = type === 'tv' ? 'series' : 'movie';
  try {
    const res = await fetch(
      `https://v3-cinemeta.strem.io/meta/${kind}/${imdbId}.json`,
      {
        headers: { Accept: 'application/json' },
        signal: AbortSignal.timeout(3000),
      },
    );
    if (!res.ok) return null;
    const data = (await res.json()) as { meta?: { imdbRating?: string | number } };
    const raw = data?.meta?.imdbRating;
    if (raw === undefined || raw === null || raw === '') return null;
    const parsed = Number.parseFloat(String(raw));
    if (!Number.isFinite(parsed) || parsed <= 0) return null;
    return Math.round(parsed * 10) / 10;
  } catch {
    return null;
  }
}
