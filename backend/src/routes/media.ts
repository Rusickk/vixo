import { Hono } from 'hono';

import type { Env, MediaType } from '../types/env';
import { withEdgeCache } from '../lib/cache';
import { fetchKpTrailers, resolveKpId } from '../lib/kp_trailers';
import { resolveLang } from '../lib/lang';
import { rateLimit } from '../lib/rate_limit';
import { fetchImdbRating } from '../lib/ratings';
import {
  createImageContext,
  TMDB_IMAGE_HOST,
  tmdbGet,
  tmdbImage,
} from '../lib/tmdb';
import {
  type HeroSlide,
  mapCard,
  mapCollectionDetails,
  mapPersonDetails,
  mapSeasonDetails,
  mapTitleDetails,
  pickBestLogo,
} from '../mappers/media_mapper';

const TTL_SEARCH = 60 * 60; // 1 hour
const TTL_CATALOG = 60 * 60 * 3; // 3 hours
const TTL_DETAILS = 60 * 60 * 12; // 12 hours
const TTL_STATIC = 60 * 60 * 24; // 24 hours
const TTL_IMAGE = 60 * 60 * 24 * 30; // 30 days

const ALLOWED_SORTS = new Set([
  'popularity.desc',
  'vote_average.desc',
  'primary_release_date.desc',
  'first_air_date.desc',
  'revenue.desc',
]);

const ALLOWED_IMAGE_SIZES = new Set([
  'w185',
  'w300',
  'w500',
  'w780',
  'w1280',
  'h632',
  'original',
]);

const SAFE_IMAGE_FILE = /^[a-zA-Z0-9_-]+\.(jpg|jpeg|png|webp)$/;

export const mediaRoutes = new Hono<{ Bindings: Env }>();

function parseMediaType(raw: string): MediaType | null {
  if (raw === 'movie' || raw === 'tv') return raw;
  return null;
}

function parsePage(raw?: string): number {
  const n = Number.parseInt(raw ?? '1', 10);
  if (!Number.isFinite(n) || n < 1) return 1;
  return Math.min(n, 50);
}

/**
 * GET /v1/img/:size/:file
 * Safe fallback TMDB image proxy (strict size & filename whitelist, 30-day Edge cache).
 */
mediaRoutes.get('/img/:size/:file', async (c) => {
  const size = c.req.param('size');
  const file = c.req.param('file');
  if (!ALLOWED_IMAGE_SIZES.has(size) || !SAFE_IMAGE_FILE.test(file)) {
    return c.json({ error: 'Invalid image parameters' }, 400);
  }

  const cache = caches.default;
  const cacheKey = new Request(
    `${new URL(c.req.url).origin}/v1/img/${size}/${file}`,
    { method: 'GET' },
  );
  const cached = await cache.match(cacheKey);
  if (cached) return cached;

  const upstream = await fetch(`https://${TMDB_IMAGE_HOST}/${size}/${file}`, {
    signal: AbortSignal.timeout(8000),
  });
  if (!upstream.ok) {
    return c.json({ error: 'Image not found' }, upstream.status === 404 ? 404 : 502);
  }

  const headers = new Headers();
  headers.set('Content-Type', upstream.headers.get('Content-Type') ?? 'image/jpeg');
  headers.set('Cache-Control', `public, max-age=${TTL_IMAGE}, immutable`);
  headers.set('Access-Control-Allow-Origin', '*');
  headers.set('X-Content-Type-Options', 'nosniff');
  headers.set('X-Robots-Tag', 'noindex, nofollow');

  const res = new Response(upstream.body, { status: 200, headers });
  c.executionCtx.waitUntil(cache.put(cacheKey, res.clone()));
  return res;
});

function qualityScore(item: Record<string, any>): number {
  const rating = Number(item.vote_average ?? 0);
  const votes = Number(item.vote_count ?? 0);
  if (rating <= 0 || votes <= 0) return 0;
  // Weighted score combining rating and vote volume so high-rated titles with real audiences rank first
  return rating * Math.log10(votes + 10);
}

function sortByRatingAndVotes<T extends Record<string, any>>(items: T[]): T[] {
  return [...items].sort((a, b) => qualityScore(b) - qualityScore(a));
}

/**
 * GET /v1/home?lang=ru|en
 * Single request for the Home screen:
 * - hero (5 slides): trending this week sorted by rating & vote count
 * - sections.movies: now playing movies sorted by rating & vote count
 * - sections.tv: fresh/airing TV shows sorted by rating & vote count
 */
mediaRoutes.get('/home', async (c) => {
  const lc = resolveLang(c.req.query('lang'), c.req.header('Accept-Language'));
  const imgCtx = createImageContext(c.env, c.req.url);

  return withEdgeCache(c, TTL_CATALOG, ['lang'], async () => {
    const [trendingRes, nowPlayingRes, tvOnAirRes, tvTrendingRes] =
      await Promise.all([
        tmdbGet<any>(c.env, '/trending/all/week', { language: lc.tmdbLang, page: 1 }),
        tmdbGet<any>(c.env, '/movie/now_playing', { language: lc.tmdbLang, page: 1 }),
        tmdbGet<any>(c.env, '/tv/on_the_air', { language: lc.tmdbLang, page: 1 }),
        tmdbGet<any>(c.env, '/trending/tv/week', { language: lc.tmdbLang, page: 1 }),
      ]);

    const trendingItems = sortByRatingAndVotes(
      (trendingRes.results ?? []).filter(
        (i: any) =>
          (i.media_type === 'movie' || i.media_type === 'tv') &&
          Boolean(i.backdrop_path),
      ),
    );

    const heroCandidates = trendingItems.slice(0, 5);
    const heroLogos = await Promise.all(
      heroCandidates.map(async (item: any) => {
        try {
          const imgs = await tmdbGet<any>(
            c.env,
            `/${item.media_type}/${item.id}/images`,
            { include_image_language: lc.imageLanguages },
          );
          return pickBestLogo(imgs.logos, lc.lang, imgCtx);
        } catch {
          return null;
        }
      }),
    );

    const hero: HeroSlide[] = heroCandidates.map((item: any, idx: number) => {
      const card = mapCard(item, undefined, imgCtx);
      return {
        type: card.type,
        ids: card.ids,
        title: card.title,
        year: card.year,
        overview: item.overview || null,
        images: {
          backdrop: tmdbImage(item.backdrop_path, 'w1280', imgCtx),
          poster: card.images.poster,
          logo: heroLogos[idx]?.image ?? null,
          logo_lang: heroLogos[idx]?.lang ?? null,
        },
      };
    });

    const movies = sortByRatingAndVotes(
      (nowPlayingRes.results ?? []).filter((i: any) => Boolean(i.poster_path)),
    )
      .slice(0, 20)
      .map((i: any) => mapCard(i, 'movie', imgCtx));

    // Merge airing + trending TV shows, deduplicate by TMDB id, sort by rating & vote count
    const tvMap = new Map<number, any>();
    for (const item of [...(tvOnAirRes.results ?? []), ...(tvTrendingRes.results ?? [])]) {
      if (item.poster_path && !tvMap.has(Number(item.id))) {
        tvMap.set(Number(item.id), item);
      }
    }
    const tv = sortByRatingAndVotes([...tvMap.values()])
      .slice(0, 20)
      .map((i: any) => mapCard(i, 'tv', imgCtx));

    return {
      lang: lc.lang,
      hero,
      sections: {
        movies,
        tv,
      },
    };
  });
});

/**
 * GET /v1/title/:type/:id?lang=ru|en
 */
mediaRoutes.get('/title/:type/:id', async (c) => {
  const type = parseMediaType(c.req.param('type'));
  const id = Number.parseInt(c.req.param('id'), 10);
  if (!type || !Number.isFinite(id) || id <= 0 || id > 100_000_000) {
    return c.json({ error: 'Invalid media type or id' }, 400);
  }

  const lc = resolveLang(c.req.query('lang'), c.req.header('Accept-Language'));
  const imgCtx = createImageContext(c.env, c.req.url);

  return withEdgeCache(c, TTL_DETAILS, ['lang'], async () => {
    const append =
      type === 'movie'
        ? 'images,videos,external_ids,credits,recommendations,similar,release_dates'
        : 'images,videos,external_ids,aggregate_credits,recommendations,similar,content_ratings,season/1';

    const raw = await tmdbGet<any>(c.env, `/${type}/${id}`, {
      language: lc.tmdbLang,
      append_to_response: append,
      include_image_language: lc.imageLanguages,
      include_video_language: lc.videoLanguages,
    });

    const imdbId: string | null = raw.external_ids?.imdb_id ?? raw.imdb_id ?? null;
    const collectionId: number | null =
      type === 'movie' && raw.belongs_to_collection?.id
        ? Number(raw.belongs_to_collection.id)
        : null;

    const [enFallback, imdbRating, rawCollection] = await Promise.all([
      lc.lang === 'ru' && (!raw.overview || !String(raw.overview).trim())
        ? tmdbGet<any>(c.env, `/${type}/${id}`, { language: 'en-US' }).catch(() => undefined)
        : Promise.resolve(undefined),
      fetchImdbRating(type, imdbId),
      collectionId
        ? tmdbGet<any>(c.env, `/collection/${collectionId}`, {
            language: lc.tmdbLang,
          }).catch(() => null)
        : Promise.resolve(null),
    ]);

    return mapTitleDetails(
      raw,
      type,
      lc.lang,
      lc.countryPriority,
      enFallback,
      imgCtx,
      imdbRating,
      rawCollection,
    );
  });
});

/**
 * GET /v1/trailers/:type/:id?imdb_id=&title=&year=
 * Dedicated Kinopoisk HLS trailers endpoint (1h cache so Yandex signed m3u8 URLs stay fresh).
 */
mediaRoutes.get('/trailers/:type/:id', async (c) => {
  const type = parseMediaType(c.req.param('type'));
  const id = Number.parseInt(c.req.param('id'), 10);
  if (!type || !Number.isFinite(id) || id <= 0 || id > 100_000_000) {
    return c.json({ error: 'Invalid media type or id' }, 400);
  }

  const imdbId = (c.req.query('imdb_id') ?? '').trim() || null;
  const title = (c.req.query('title') ?? '').trim() || null;
  const rawYear = Number.parseInt(c.req.query('year') ?? '', 10);
  const year = Number.isFinite(rawYear) && rawYear > 1900 ? rawYear : null;
  const imgCtx = createImageContext(c.env, c.req.url);

  return withEdgeCache(
    c,
    TTL_SEARCH, // 1 hour — keeps Yandex signed HLS URLs valid
    ['imdb_id', 'title', 'year'],
    async () => {
      const kpId = await resolveKpId(c.env, {
        imdbId,
        tmdbId: id,
        type,
        title,
        year,
      });

      if (!kpId) {
        return { kp_id: null, trailers: [] };
      }

      const trailers = await fetchKpTrailers(c.env, kpId, imgCtx);
      return { kp_id: kpId, trailers };
    },
  );
});

/**
 * GET /v1/title/tv/:id/season/:season?lang=ru|en
 */
mediaRoutes.get('/title/tv/:id/season/:season', async (c) => {
  const id = Number.parseInt(c.req.param('id'), 10);
  const season = Number.parseInt(c.req.param('season'), 10);
  if (!Number.isFinite(id) || id <= 0 || !Number.isFinite(season) || season < 0 || season > 200) {
    return c.json({ error: 'Invalid tv id or season number' }, 400);
  }

  const lc = resolveLang(c.req.query('lang'), c.req.header('Accept-Language'));
  const imgCtx = createImageContext(c.env, c.req.url);

  return withEdgeCache(c, TTL_DETAILS, ['lang'], async () => {
    const raw = await tmdbGet<any>(c.env, `/tv/${id}/season/${season}`, {
      language: lc.tmdbLang,
    });
    return mapSeasonDetails(raw, id, lc.lang, imgCtx);
  });
});

/**
 * GET /v1/catalog?type=movie|tv&genre=&year=&sort=&page=&lang=ru|en
 */
mediaRoutes.get('/catalog', async (c) => {
  const type = parseMediaType(c.req.query('type') ?? 'movie');
  if (!type) return c.json({ error: 'Invalid type (expected movie or tv)' }, 400);

  const lc = resolveLang(c.req.query('lang'), c.req.header('Accept-Language'));
  const imgCtx = createImageContext(c.env, c.req.url);
  const page = parsePage(c.req.query('page'));
  const genre = c.req.query('genre')?.replace(/[^0-9,]/g, '');
  const rawYear = c.req.query('year');
  const yearNum = rawYear ? Number.parseInt(rawYear, 10) : null;
  const year = yearNum && yearNum >= 1900 && yearNum <= 2035 ? String(yearNum) : undefined;
  const requestedSort = c.req.query('sort') ?? 'popularity.desc';
  const sort = ALLOWED_SORTS.has(requestedSort) ? requestedSort : 'popularity.desc';

  return withEdgeCache(
    c,
    TTL_CATALOG,
    ['lang', 'type', 'genre', 'year', 'sort', 'page'],
    async () => {
      const params: Record<string, string | number | boolean | undefined> = {
        language: lc.tmdbLang,
        page,
        sort_by: sort,
        with_genres: genre || undefined,
        'vote_count.gte': sort === 'vote_average.desc' ? 200 : undefined,
      };

      if (year) {
        if (type === 'movie') {
          params.primary_release_year = year;
        } else {
          params.first_air_date_year = year;
        }
      }

      const raw = await tmdbGet<any>(c.env, `/discover/${type}`, params);
      return {
        lang: lc.lang,
        type,
        page: Number(raw.page ?? page),
        total_pages: Math.min(Number(raw.total_pages ?? 1), 50),
        total_results: Number(raw.total_results ?? 0),
        items: (raw.results ?? []).map((i: any) => mapCard(i, type, imgCtx)),
      };
    },
  );
});

/**
 * GET /v1/genres?type=movie|tv&lang=ru|en
 */
mediaRoutes.get('/genres', async (c) => {
  const type = parseMediaType(c.req.query('type') ?? 'movie');
  if (!type) return c.json({ error: 'Invalid type (expected movie or tv)' }, 400);

  const lc = resolveLang(c.req.query('lang'), c.req.header('Accept-Language'));

  return withEdgeCache(c, TTL_STATIC, ['lang', 'type'], async () => {
    const raw = await tmdbGet<any>(c.env, `/genre/${type}/list`, {
      language: lc.tmdbLang,
    });
    return {
      lang: lc.lang,
      type,
      genres: raw.genres ?? [],
    };
  });
});

/**
 * GET /v1/search?q=&type=multi|movie|tv&page=&lang=ru|en
 */
mediaRoutes.get(
  '/search',
  rateLimit({ keyPrefix: 'search', maxRequests: 20, windowMs: 60_000 }),
  async (c) => {
    const query = (c.req.query('q') ?? '').trim();
    if (query.length < 2) {
      return c.json({ items: [], page: 1, total_pages: 0, total_results: 0 });
    }
    if (query.length > 80) {
      return c.json({ error: 'Search query too long (max 80 chars)' }, 400);
    }

    const rawType = c.req.query('type') ?? 'multi';
    if (rawType !== 'multi' && rawType !== 'movie' && rawType !== 'tv') {
      return c.json({ error: 'Invalid search type' }, 400);
    }

    const lc = resolveLang(c.req.query('lang'), c.req.header('Accept-Language'));
    const imgCtx = createImageContext(c.env, c.req.url);
    const page = Math.min(parsePage(c.req.query('page')), 20);

    return withEdgeCache(c, TTL_SEARCH, ['q', 'type', 'page', 'lang'], async () => {
      const raw = await tmdbGet<any>(c.env, `/search/${rawType}`, {
        query,
        language: lc.tmdbLang,
        page,
        include_adult: false,
      });

      const filtered = (raw.results ?? []).filter((item: any) =>
        rawType === 'multi'
          ? item.media_type === 'movie' || item.media_type === 'tv'
          : true,
      );

      const fallbackType = rawType === 'multi' ? undefined : rawType;

      return {
        lang: lc.lang,
        query,
        page: Number(raw.page ?? page),
        total_pages: Math.min(Number(raw.total_pages ?? 1), 20),
        total_results: Number(raw.total_results ?? 0),
        items: filtered.map((i: any) => mapCard(i, fallbackType, imgCtx)),
      };
    });
  },
);

/**
 * GET /v1/person/:id?lang=ru|en
 */
mediaRoutes.get('/person/:id', async (c) => {
  const id = Number.parseInt(c.req.param('id'), 10);
  if (!Number.isFinite(id) || id <= 0 || id > 100_000_000) {
    return c.json({ error: 'Invalid person id' }, 400);
  }

  const lc = resolveLang(c.req.query('lang'), c.req.header('Accept-Language'));
  const imgCtx = createImageContext(c.env, c.req.url);

  return withEdgeCache(c, TTL_STATIC, ['lang'], async () => {
    const raw = await tmdbGet<any>(c.env, `/person/${id}`, {
      language: lc.tmdbLang,
      append_to_response: 'combined_credits',
    });

    let enFallback: Record<string, any> | undefined;
    if (lc.lang === 'ru' && (!raw.biography || !String(raw.biography).trim())) {
      try {
        enFallback = await tmdbGet<any>(c.env, `/person/${id}`, {
          language: 'en-US',
        });
      } catch {
        enFallback = undefined;
      }
    }

    return mapPersonDetails(raw, lc.lang, enFallback, imgCtx);
  });
});

/**
 * GET /v1/collection/:id?lang=ru|en
 */
mediaRoutes.get('/collection/:id', async (c) => {
  const id = Number.parseInt(c.req.param('id'), 10);
  if (!Number.isFinite(id) || id <= 0 || id > 100_000_000) {
    return c.json({ error: 'Invalid collection id' }, 400);
  }

  const lc = resolveLang(c.req.query('lang'), c.req.header('Accept-Language'));
  const imgCtx = createImageContext(c.env, c.req.url);

  return withEdgeCache(c, TTL_STATIC, ['lang'], async () => {
    const raw = await tmdbGet<any>(c.env, `/collection/${id}`, {
      language: lc.tmdbLang,
    });
    return mapCollectionDetails(raw, lc.lang, imgCtx);
  });
});
