import type { Env } from '../types/env';
import type { ImagePair, ImageUrlContext } from '../mappers/media_mapper';

export interface KpTrailerItem {
  key: string;
  name: string;
  type: 'Trailer' | 'Teaser' | 'Other';
  site: 'Kinopoisk';
  lang: string;
  official: boolean;
  published_at: string | null;
  duration: number | null;
  stream_url: string;
  thumbnail: ImagePair | null;
}

interface ResolveKpParams {
  imdbId: string | null;
  tmdbId: number;
  type: 'movie' | 'tv';
  title?: string | null;
  year?: number | null;
}

function classifyKpTrailerType(title: string, isMain: boolean): 'Trailer' | 'Teaser' | 'Other' {
  const lower = title.toLowerCase();
  if (lower.includes('тизер') || lower.includes('teaser')) return 'Teaser';
  if (lower.includes('трейлер') || lower.includes('trailer') || isMain) return 'Trailer';
  return 'Other';
}

function buildKpThumb(avatarsUrl: string | null | undefined, imgCtx?: ImageUrlContext): ImagePair | null {
  if (!avatarsUrl || typeof avatarsUrl !== 'string') return null;
  const trimmed = avatarsUrl.trim();
  if (!trimmed) return null;
  const normalized = trimmed.startsWith('//')
    ? `https:${trimmed}`
    : trimmed.startsWith('http')
      ? trimmed
      : `https://${trimmed}`;
  const direct = normalized.endsWith('/600x380') || normalized.endsWith('/orig')
    ? normalized
    : `${normalized.replace(/\/+$/, '')}/600x380`;
  const proxy = imgCtx?.proxyUrl
    ? `${imgCtx.proxyUrl}?url=${encodeURIComponent(direct)}`
    : `https://wsrv.nl/?url=${encodeURIComponent(direct)}&output=webp&q=85`;
  return { direct, proxy };
}

async function readKpFromDb(
  env: Env,
  type: 'movie' | 'tv',
  tmdbId: number,
  imdbId: string | null,
): Promise<number | null> {
  if (!env.DB) return null;
  try {
    const byTmdb = await env.DB.prepare(
      'SELECT kp_id FROM kp_cache WHERE media_type = ? AND tmdb_id = ? LIMIT 1',
    )
      .bind(type, tmdbId)
      .first<{ kp_id: number }>();
    if (byTmdb && Number(byTmdb.kp_id) > 0) {
      return Number(byTmdb.kp_id);
    }

    if (imdbId) {
      const byImdb = await env.DB.prepare(
        'SELECT kp_id FROM kp_cache WHERE imdb_id = ? LIMIT 1',
      )
        .bind(imdbId)
        .first<{ kp_id: number }>();
      if (byImdb && Number(byImdb.kp_id) > 0) {
        return Number(byImdb.kp_id);
      }
    }
  } catch {
    // Non-fatal if D1 is temporarily unavailable
  }
  return null;
}

async function saveKpToDb(
  env: Env,
  params: ResolveKpParams,
  kpId: number,
  source: string,
): Promise<void> {
  if (!env.DB || kpId <= 0 || params.tmdbId <= 0) return;
  try {
    await env.DB.prepare(
      `INSERT INTO kp_cache (media_type, tmdb_id, imdb_id, kp_id, source, updated_at)
       VALUES (?, ?, ?, ?, ?, ?)
       ON CONFLICT(media_type, tmdb_id) DO UPDATE SET
         imdb_id = COALESCE(excluded.imdb_id, kp_cache.imdb_id),
         kp_id = excluded.kp_id,
         source = excluded.source,
         updated_at = excluded.updated_at`,
    )
      .bind(
        params.type,
        params.tmdbId,
        params.imdbId,
        kpId,
        source,
        Math.floor(Date.now() / 1000),
      )
      .run();
  } catch {
    // Non-fatal
  }
}

async function resolveViaKinoApi(
  env: Env,
  params: ResolveKpParams,
): Promise<number | null> {
  const key = env.KINOAPI_KEY;
  if (!key) return null;

  const headers = {
    Authorization: `Bearer ${key}`,
    'User-Agent': 'Vixo/1.0',
  };

  if (params.imdbId) {
    try {
      const res = await fetch(
        `https://kinoapi.lampac.dev/api/v1/titles/by/imdb/${encodeURIComponent(params.imdbId)}`,
        { headers, signal: AbortSignal.timeout(3000) },
      );
      if (res.ok) {
        const json = (await res.json()) as any;
        const kp = Number(json?.data?.id?.kinopoisk);
        if (Number.isFinite(kp) && kp > 0) return kp;
      }
    } catch {
      // continue
    }
  }

  if (params.tmdbId > 0) {
    try {
      const res = await fetch(
        `https://kinoapi.lampac.dev/api/v1/titles/by/tmdb/${params.tmdbId}?type=${params.type}`,
        { headers, signal: AbortSignal.timeout(3000) },
      );
      if (res.ok) {
        const json = (await res.json()) as any;
        const kp = Number(json?.data?.id?.kinopoisk);
        if (Number.isFinite(kp) && kp > 0) return kp;
      }
    } catch {
      // continue
    }
  }

  if (params.title && params.year && params.year > 1900) {
    try {
      const res = await fetch(
        `https://kinoapi.lampac.dev/api/v1/titles/search?q=${encodeURIComponent(params.title)}`,
        { headers, signal: AbortSignal.timeout(3000) },
      );
      if (res.ok) {
        const json = (await res.json()) as any;
        const items: any[] = Array.isArray(json?.data) ? json.data : [];
        const matched = items.find(
          (item) =>
            (!item?.type || item.type === params.type) &&
            Number(item?.release?.year) === params.year &&
            Number(item?.id?.kinopoisk) > 0,
        );
        if (matched) return Number(matched.id.kinopoisk);
      }
    } catch {
      // ignore
    }
  }

  return null;
}

async function resolveViaWikidata(imdbId: string | null): Promise<number | null> {
  if (!imdbId || !/^tt\d+$/.test(imdbId)) return null;
  try {
    const sparql = `SELECT ?kp WHERE { ?item wdt:P345 "${imdbId}" ; wdt:P2603 ?kp . } LIMIT 1`;
    const res = await fetch(
      `https://query.wikidata.org/sparql?format=json&query=${encodeURIComponent(sparql)}`,
      {
        headers: {
          Accept: 'application/sparql-results+json',
          'User-Agent': 'Vixo/1.0 (https://api.vixo.workers.dev)',
        },
        signal: AbortSignal.timeout(3500),
      },
    );
    if (!res.ok) return null;
    const json = (await res.json()) as any;
    const raw = json?.results?.bindings?.[0]?.kp?.value;
    const kp = Number.parseInt(String(raw ?? ''), 10);
    return Number.isFinite(kp) && kp > 0 ? kp : null;
  } catch {
    return null;
  }
}

/**
 * 3-layer Kinopoisk ID resolver:
 * 1. Vixo Cloudflare D1 `kp_cache` (<5ms, permanent, zero external deps).
 * 2. `kinoapi.lampac.dev` (by IMDb -> TMDB -> title+year) -> saved to D1.
 * 3. Official Wikidata SPARQL (`P345` IMDb -> `P2603` Kinopoisk) -> saved to D1.
 */
export async function resolveKpId(
  env: Env,
  params: ResolveKpParams,
): Promise<number | null> {
  // 1. Check our own D1 database first
  const cached = await readKpFromDb(env, params.type, params.tmdbId, params.imdbId);
  if (cached) return cached;

  // 2. Try KinoAPI
  const fromKinoApi = await resolveViaKinoApi(env, params);
  if (fromKinoApi) {
    await saveKpToDb(env, params, fromKinoApi, 'kinoapi');
    return fromKinoApi;
  }

  // 3. Fallback: official Wikidata open dataset (survives even if KinoAPI goes down)
  const fromWikidata = await resolveViaWikidata(params.imdbId);
  if (fromWikidata) {
    await saveKpToDb(env, params, fromWikidata, 'wikidata');
    return fromWikidata;
  }

  return null;
}

export async function fetchKpTrailers(
  env: Env,
  kpId: number,
  imgCtx?: ImageUrlContext,
): Promise<KpTrailerItem[]> {
  const oauth = env.KP_TRAILER_OAUTH;
  if (!oauth || !Number.isFinite(kpId) || kpId <= 0) return [];

  try {
    const res = await fetch(
      'https://graphql.kinopoisk.ru/graphql?operationName=MovieMobileDetailsTrailers',
      {
        method: 'POST',
        headers: {
          'service-id': '76',
          'x-device-os': 'android',
          authorization: `OAuth ${oauth}`,
          'Content-Type': 'application/json',
          'User-Agent': 'Mozilla/5.0',
        },
        body: JSON.stringify({
          query:
            'query MovieMobileDetailsTrailers($movieId: Long!, $offset: Int!, $limit: Int!) { movie(id: $movieId) { trailers(offset: $offset, limit: $limit, orderBy: IS_MAIN_MAKE_DATE_DESC) { offset limit total items { __typename ...trailerFragment } } } }  fragment imageFragment on Image { avatarsUrl fallbackUrl }  fragment trailerFragment on Trailer { contentUuid duration id isMain preview { __typename ...imageFragment } streamUrl title createdAt }',
          variables: { movieId: kpId, offset: 0, limit: 25 },
        }),
        signal: AbortSignal.timeout(4500),
      },
    );

    if (!res.ok) return [];
    const json = (await res.json()) as any;
    const rawItems: any[] = json?.data?.movie?.trailers?.items ?? [];
    if (!Array.isArray(rawItems) || rawItems.length === 0) return [];

    const seen = new Set<string>();
    const out: KpTrailerItem[] = [];

    for (const item of rawItems) {
      const streamUrl = typeof item?.streamUrl === 'string' ? item.streamUrl.trim() : '';
      if (!streamUrl || seen.has(streamUrl)) continue;
      seen.add(streamUrl);

      const title =
        (typeof item?.title === 'string' && item.title.trim()) || 'Трейлер';
      const isMain = Boolean(item?.isMain);
      const duration =
        typeof item?.duration === 'number' && item.duration > 0
          ? Math.round(item.duration)
          : null;

      out.push({
        key: String(item?.id ?? item?.contentUuid ?? out.length),
        name: title,
        type: classifyKpTrailerType(title, isMain),
        site: 'Kinopoisk',
        lang: 'ru',
        official: isMain,
        published_at: item?.createdAt ? String(item.createdAt) : null,
        duration,
        stream_url: streamUrl,
        thumbnail: buildKpThumb(
          item?.preview?.avatarsUrl || item?.preview?.fallbackUrl,
          imgCtx,
        ),
      });
    }

    return out;
  } catch {
    return [];
  }
}
