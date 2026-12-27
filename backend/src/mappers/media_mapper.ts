import type { Lang, MediaType } from '../types/env';
import { type ImagePair, type ImageUrlContext, tmdbImage } from '../lib/tmdb';

// Compact card used in carousels, catalog grids, search, and recommendations.
// Includes ids/ratings slots ready for future Kinopoisk (kp) and IMDb enrichment.
export interface MediaCard {
  type: MediaType;
  ids: {
    tmdb: number;
    imdb: string | null;
    kp: number | null;
  };
  ratings: {
    tmdb: number | null;
    vote_count: number;
    imdb: number | null;
    kp: number | null;
  };
  title: string;
  original_title: string | null;
  year: number | null;
  release_date: string | null;
  genre_ids: number[];
  images: {
    poster: ImagePair | null;
    backdrop: ImagePair | null;
  };
}

export interface HeroSlide {
  type: MediaType;
  ids: {
    tmdb: number;
    imdb: string | null;
    kp: number | null;
  };
  title: string;
  year: number | null;
  overview: string | null;
  images: {
    backdrop: ImagePair | null;
    poster: ImagePair | null;
    logo: ImagePair | null;
    logo_lang: string | null;
  };
}

export interface PickedLogo {
  image: ImagePair;
  lang: string | null;
}

function parseYear(date?: string | null): number | null {
  if (!date || date.length < 4) return null;
  const y = Number.parseInt(date.slice(0, 4), 10);
  return Number.isFinite(y) ? y : null;
}

function roundRating(val?: number | null): number | null {
  if (typeof val !== 'number' || !Number.isFinite(val) || val <= 0) return null;
  return Math.round(val * 10) / 10;
}

export function pickBestLogo(
  logos: Array<{ file_path?: string; iso_639_1?: string | null; vote_average?: number }> | undefined,
  lang: Lang,
  imgCtx?: ImageUrlContext,
): PickedLogo | null {
  if (!logos || logos.length === 0) return null;

  const preferredOrder = lang === 'ru' ? ['ru', 'en', null] : ['en', null];
  for (const code of preferredOrder) {
    const matches = logos
      .filter((l) => (l.iso_639_1 ?? null) === code && l.file_path && !l.file_path.endsWith('.svg'))
      .sort((a, b) => (b.vote_average ?? 0) - (a.vote_average ?? 0));
    if (matches.length > 0) {
      const image = tmdbImage(matches[0].file_path, 'w500', imgCtx);
      if (image) return { image, lang: matches[0].iso_639_1 ?? null };
    }
  }

  const anyPng = logos.find((l) => l.file_path && !l.file_path.endsWith('.svg')) ?? logos[0];
  const image = tmdbImage(anyPng?.file_path, 'w500', imgCtx);
  return image ? { image, lang: anyPng?.iso_639_1 ?? null } : null;
}

export function mapCard(
  raw: Record<string, any>,
  fallbackType?: MediaType,
  imgCtx?: ImageUrlContext,
): MediaCard {
  const type: MediaType =
    raw.media_type === 'tv' || raw.media_type === 'movie'
      ? raw.media_type
      : fallbackType ?? (raw.first_air_date ? 'tv' : 'movie');

  const releaseDate: string | null =
    (type === 'movie' ? raw.release_date : raw.first_air_date) || null;

  return {
    type,
    ids: {
      tmdb: Number(raw.id),
      imdb: raw.imdb_id ?? raw.external_ids?.imdb_id ?? null,
      kp: null,
    },
    ratings: {
      tmdb: roundRating(raw.vote_average),
      vote_count: Number(raw.vote_count ?? 0),
      imdb: null,
      kp: null,
    },
    title: String(type === 'movie' ? raw.title ?? raw.original_title ?? '' : raw.name ?? raw.original_name ?? ''),
    original_title:
      (type === 'movie' ? raw.original_title : raw.original_name) || null,
    year: parseYear(releaseDate),
    release_date: releaseDate,
    genre_ids: Array.isArray(raw.genre_ids)
      ? raw.genre_ids
      : Array.isArray(raw.genres)
        ? raw.genres.map((g: any) => Number(g.id))
        : [],
    images: {
      poster: tmdbImage(raw.poster_path, 'w500', imgCtx),
      backdrop: tmdbImage(raw.backdrop_path, 'w1280', imgCtx),
    },
  };
}

function normalizeAgeRating(rawCert: string | null | undefined): string | null {
  if (!rawCert) return null;
  const cert = rawCert.trim().toUpperCase().replace(/^FSK\s*/, '');
  if (!cert || cert === 'NR' || cert === 'UR' || cert === 'UNRATED' || cert === 'N/A') {
    return null;
  }

  const map: Record<string, string> = {
    '0+': '0+',
    '0': '0+',
    G: '0+',
    U: '0+',
    'TV-Y': '0+',
    'TV-G': '0+',
    '6+': '6+',
    '6': '6+',
    PG: '6+',
    'TV-Y7': '6+',
    'TV-Y7-FV': '6+',
    '12+': '12+',
    '12': '12+',
    '12A': '12+',
    'PG-13': '12+',
    'TV-PG': '12+',
    '14+': '16+',
    '14': '16+',
    '15': '16+',
    '15+': '16+',
    '16+': '16+',
    '16': '16+',
    'TV-14': '16+',
    '18+': '18+',
    '18': '18+',
    R: '18+',
    'NC-17': '18+',
    'TV-MA': '18+',
    X: '18+',
  };

  if (map[cert]) return map[cert];

  // Fallback for numeric ratings like "13+", "17", etc.
  const digits = cert.match(/^(\d{1,2})\+?$/);
  if (digits) {
    const age = Number.parseInt(digits[1], 10);
    if (age <= 5) return '0+';
    if (age <= 10) return '6+';
    if (age <= 13) return '12+';
    if (age <= 16) return '16+';
    return '18+';
  }

  return null;
}

function extractAgeRating(
  raw: Record<string, any>,
  type: MediaType,
  countryPriority: string[],
): string | null {
  const order = [...new Set([...countryPriority, 'RU', 'US', 'GB', 'DE'])];

  if (type === 'movie') {
    const results: any[] = raw.release_dates?.results ?? [];
    for (const country of order) {
      const entry = results.find((r) => r.iso_3166_1 === country);
      const dates: any[] = entry?.release_dates ?? [];
      for (const d of dates) {
        const normalized = normalizeAgeRating(d?.certification);
        if (normalized) return normalized;
      }
    }
    return null;
  }

  const results: any[] = raw.content_ratings?.results ?? [];
  for (const country of order) {
    const entry = results.find((r) => r.iso_3166_1 === country);
    const normalized = normalizeAgeRating(entry?.rating);
    if (normalized) return normalized;
  }
  return null;
}

function youtubeThumb(key: string, imgCtx?: ImageUrlContext): ImagePair {
  const direct = `https://i.ytimg.com/vi/${key}/hqdefault.jpg`;
  const proxy = imgCtx?.proxyUrl
    ? `${imgCtx.proxyUrl}?url=${encodeURIComponent(direct)}`
    : `https://wsrv.nl/?url=${encodeURIComponent(direct)}&output=webp&q=85`;
  return { direct, proxy };
}

function videoTypeRank(type: string): number {
  switch (type) {
    case 'Trailer':
      return 0;
    case 'Teaser':
      return 1;
    case 'Opening Credits':
      return 2;
    case 'Clip':
      return 3;
    case 'Featurette':
      return 4;
    case 'Behind the Scenes':
      return 5;
    default:
      return 6;
  }
}

function extractTrailers(
  videos: Array<Record<string, any>> | undefined,
  lang: Lang,
  imgCtx?: ImageUrlContext,
) {
  if (!videos || videos.length === 0) return [];

  const seenKeys = new Set<string>();
  const filtered: Array<Record<string, any>> = [];

  for (const v of videos) {
    const key = String(v.key ?? '').trim();
    if (!key || seenKeys.has(key)) continue;
    if (v.site !== 'YouTube') continue;
    seenKeys.add(key);
    filtered.push(v);
  }

  filtered.sort((a, b) => {
    const aTypeRank = videoTypeRank(String(a.type ?? ''));
    const bTypeRank = videoTypeRank(String(b.type ?? ''));
    if (aTypeRank !== bTypeRank) return aTypeRank - bTypeRank;
    const aLangMatch = a.iso_639_1 === lang ? 2 : a.iso_639_1 === 'en' ? 1 : 0;
    const bLangMatch = b.iso_639_1 === lang ? 2 : b.iso_639_1 === 'en' ? 1 : 0;
    if (aLangMatch !== bLangMatch) return bLangMatch - aLangMatch;
    if (Boolean(a.official) !== Boolean(b.official)) return a.official ? -1 : 1;
    const aDate = String(a.published_at ?? '');
    const bDate = String(b.published_at ?? '');
    return bDate.localeCompare(aDate);
  });

  return filtered.slice(0, 30).map((v) => {
    const key = String(v.key).trim();
    return {
      key,
      name: String(v.name ?? '').trim() || String(v.type ?? 'Trailer'),
      type: String(v.type ?? 'Trailer'),
      site: 'YouTube',
      lang: v.iso_639_1 ?? null,
      official: Boolean(v.official),
      published_at: v.published_at ? String(v.published_at) : null,
      thumbnail: youtubeThumb(key, imgCtx),
    };
  });
}

export function mapTitleDetails(
  raw: Record<string, any>,
  type: MediaType,
  lang: Lang,
  countryPriority: string[],
  enFallback?: Record<string, any>,
  imgCtx?: ImageUrlContext,
  imdbRating?: number | null,
  rawCollection?: Record<string, any> | null,
) {
  const releaseDate: string | null =
    (type === 'movie' ? raw.release_date : raw.first_air_date) || null;
  const lastAirDate: string | null = type === 'tv' ? raw.last_air_date || null : null;

  const overview =
    (raw.overview && String(raw.overview).trim()) ||
    (enFallback?.overview && String(enFallback.overview).trim()) ||
    null;

  const tagline =
    (raw.tagline && String(raw.tagline).trim()) ||
    (enFallback?.tagline && String(enFallback.tagline).trim()) ||
    null;

  let runtime: number | null = null;
  if (type === 'movie') {
    runtime = typeof raw.runtime === 'number' && raw.runtime > 0 ? raw.runtime : null;
  } else {
    // Average episode runtime across Season 1 episodes when available
    const s1Episodes: any[] = raw['season/1']?.episodes ?? [];
    const validRuntimes = s1Episodes
      .map((ep) => Number(ep.runtime))
      .filter((n) => Number.isFinite(n) && n > 0);
    if (validRuntimes.length > 0) {
      const sum = validRuntimes.reduce((acc, v) => acc + v, 0);
      runtime = Math.round(sum / validRuntimes.length);
    } else if (Array.isArray(raw.episode_run_time) && raw.episode_run_time.length > 0) {
      const first = Number(raw.episode_run_time[0]);
      runtime = Number.isFinite(first) && first > 0 ? first : null;
    } else if (typeof raw.last_episode_to_air?.runtime === 'number') {
      runtime = raw.last_episode_to_air.runtime;
    }
  }

  const castList: any[] =
    type === 'tv'
      ? raw.aggregate_credits?.cast ?? raw.credits?.cast ?? []
      : raw.credits?.cast ?? [];
  const crewList: any[] =
    type === 'tv'
      ? raw.aggregate_credits?.crew ?? raw.credits?.crew ?? []
      : raw.credits?.crew ?? [];

  function pickCrew(
    predicate: (c: any, job: string) => boolean,
    limit = 10,
  ) {
    const seen = new Set<number>();
    const out: Array<{ id: number; name: string; job: string | null; photo: ImagePair | null }> = [];
    for (const c of crewList) {
      const jobs: string[] = Array.isArray(c.jobs)
        ? c.jobs.map((j: any) => String(j.job ?? ''))
        : [String(c.job ?? '')];
      const matchedJob = jobs.find((j) => predicate(c, j));
      if (!matchedJob) continue;
      const id = Number(c.id);
      if (seen.has(id)) continue;
      seen.add(id);
      out.push({
        id,
        name: String(c.name),
        job: matchedJob || null,
        photo: tmdbImage(c.profile_path, 'w185', imgCtx),
      });
      if (out.length >= limit) break;
    }
    return out;
  }

  const directors = pickCrew((_, j) => j === 'Director' || j === 'Series Director', 8);
  if (type === 'tv' && directors.length === 0 && Array.isArray(raw.created_by)) {
    for (const creator of raw.created_by.slice(0, 5)) {
      directors.push({
        id: Number(creator.id),
        name: String(creator.name),
        job: 'Creator',
        photo: tmdbImage(creator.profile_path, 'w185', imgCtx),
      });
    }
  }

  const writers = pickCrew((c) => c.department === 'Writing', 10);
  const producers = pickCrew(
    (c, j) =>
      c.department === 'Production' &&
      (j === 'Producer' || j === 'Executive Producer' || j === 'Co-Producer'),
    10,
  );
  const composers = pickCrew(
    (_, j) =>
      j === 'Original Music Composer' ||
      j === 'Music' ||
      j === 'Composer',
    6,
  );
  const cinematographers = pickCrew(
    (_, j) => j === 'Director of Photography' || j === 'Cinematography',
    6,
  );

  const stills: ImagePair[] = (raw.images?.backdrops ?? [])
    .slice(0, 12)
    .map((b: any) => tmdbImage(b.file_path, 'w1280', imgCtx))
    .filter((u: ImagePair | null): u is ImagePair => Boolean(u));

  const seasons =
    type === 'tv' && Array.isArray(raw.seasons)
      ? raw.seasons.map((s: any) => ({
          id: Number(s.id),
          season_number: Number(s.season_number),
          name: String(s.name ?? ''),
          overview: s.overview || null,
          air_date: s.air_date || null,
          episode_count: Number(s.episode_count ?? 0),
          rating: roundRating(s.vote_average),
          poster: tmdbImage(s.poster_path, 'w500', imgCtx),
        }))
      : null;

  return {
    type,
    lang,
    ids: {
      tmdb: Number(raw.id),
      imdb: raw.external_ids?.imdb_id ?? raw.imdb_id ?? null,
      kp: null,
    },
    ratings: {
      tmdb: roundRating(raw.vote_average),
      vote_count: Number(raw.vote_count ?? 0),
      imdb: imdbRating ?? null,
      kp: null,
    },
    title: String(type === 'movie' ? raw.title ?? raw.original_title ?? '' : raw.name ?? raw.original_name ?? ''),
    original_title:
      (type === 'movie' ? raw.original_title : raw.original_name) || null,
    tagline,
    overview,
    status: raw.status || null,
    release_date: releaseDate,
    year: parseYear(releaseDate),
    end_year: parseYear(lastAirDate),
    runtime,
    age_rating: extractAgeRating(raw, type, countryPriority),
    original_language: raw.original_language || null,
    genres: Array.isArray(raw.genres)
      ? raw.genres.map((g: any) => ({ id: Number(g.id), name: String(g.name) }))
      : [],
    countries: Array.isArray(raw.production_countries)
      ? raw.production_countries.map((c: any) => ({
          code: String(c.iso_3166_1),
          name: String(c.name),
        }))
      : [],
    budget: type === 'movie' && typeof raw.budget === 'number' && raw.budget > 0 ? raw.budget : null,
    revenue: type === 'movie' && typeof raw.revenue === 'number' && raw.revenue > 0 ? raw.revenue : null,
    production_companies: Array.isArray(raw.production_companies)
      ? raw.production_companies.slice(0, 8).map((c: any) => ({
          id: Number(c.id),
          name: String(c.name),
          logo: tmdbImage(c.logo_path, 'w185', imgCtx),
        }))
      : [],
    collection: rawCollection
      ? mapCollectionDetails(rawCollection, lang, imgCtx)
      : raw.belongs_to_collection
        ? {
            id: Number(raw.belongs_to_collection.id),
            lang,
            name: String(raw.belongs_to_collection.name),
            overview: null,
            images: {
              poster: tmdbImage(raw.belongs_to_collection.poster_path, 'w500', imgCtx),
              backdrop: tmdbImage(raw.belongs_to_collection.backdrop_path, 'w1280', imgCtx),
            },
            parts: [],
          }
        : null,
    seasons_count: type === 'tv' ? Number(raw.number_of_seasons ?? 0) : null,
    episodes_count: type === 'tv' ? Number(raw.number_of_episodes ?? 0) : null,
    seasons,
    images: (() => {
      const picked = pickBestLogo(raw.images?.logos, lang, imgCtx);
      return {
        poster: tmdbImage(raw.poster_path, 'w780', imgCtx),
        backdrop: tmdbImage(raw.backdrop_path, 'w1280', imgCtx),
        logo: picked?.image ?? null,
        logo_lang: picked?.lang ?? null,
        stills,
      };
    })(),
    trailers: extractTrailers(raw.videos?.results, lang, imgCtx),
    cast: castList.slice(0, 20).map((p) => ({
      id: Number(p.id),
      name: String(p.name),
      character:
        (Array.isArray(p.roles) && p.roles.length > 0
          ? p.roles[0]?.character
          : p.character) || null,
      photo: tmdbImage(p.profile_path, 'w185', imgCtx),
    })),
    crew: {
      directors,
      writers,
      producers,
      composers,
      cinematographers,
    },
    recommendations: (raw.recommendations?.results ?? [])
      .slice(0, 16)
      .map((item: any) => mapCard(item, type, imgCtx)),
    similar: (raw.similar?.results ?? [])
      .slice(0, 16)
      .map((item: any) => mapCard(item, type, imgCtx)),
  };
}

export function mapSeasonDetails(
  raw: Record<string, any>,
  tvId: number,
  lang: Lang,
  imgCtx?: ImageUrlContext,
) {
  return {
    tv_id: tvId,
    lang,
    season_number: Number(raw.season_number),
    name: String(raw.name ?? ''),
    overview: raw.overview || null,
    air_date: raw.air_date || null,
    poster: tmdbImage(raw.poster_path, 'w500', imgCtx),
    episodes: (raw.episodes ?? []).map((ep: any) => ({
      id: Number(ep.id),
      episode_number: Number(ep.episode_number),
      season_number: Number(ep.season_number),
      name: String(ep.name ?? ''),
      overview: ep.overview || null,
      air_date: ep.air_date || null,
      runtime: typeof ep.runtime === 'number' ? ep.runtime : null,
      rating: roundRating(ep.vote_average),
      still: tmdbImage(ep.still_path, 'w780', imgCtx),
    })),
  };
}

interface FilmographyEntry {
  id: number;
  type: MediaType;
  title: string;
  original_title: string | null;
  year: number | null;
  role: string | null;
  rating: number | null;
}

function mapFilmographyItem(raw: Record<string, any>, roleField: 'character' | 'job'): FilmographyEntry | null {
  const type = raw.media_type === 'tv' ? 'tv' : raw.media_type === 'movie' ? 'movie' : null;
  if (!type) return null;
  const date: string | null = (type === 'movie' ? raw.release_date : raw.first_air_date) || null;
  return {
    id: Number(raw.id),
    type,
    title: String(type === 'movie' ? raw.title ?? raw.original_title ?? '' : raw.name ?? raw.original_name ?? ''),
    original_title: (type === 'movie' ? raw.original_title : raw.original_name) || null,
    year: parseYear(date),
    role: raw[roleField] ? String(raw[roleField]).trim() || null : null,
    rating: roundRating(raw.vote_average),
  };
}

function dedupeAndSortFilmography(items: FilmographyEntry[]): FilmographyEntry[] {
  const byKey = new Map<string, FilmographyEntry>();
  for (const item of items) {
    const key = `${item.type}:${item.id}`;
    const existing = byKey.get(key);
    if (!existing) {
      byKey.set(key, item);
    } else if (!existing.role && item.role) {
      byKey.set(key, item);
    }
  }
  return [...byKey.values()].sort((a, b) => {
    const ya = a.year ?? 9999;
    const yb = b.year ?? 9999;
    if (ya !== yb) return yb - ya;
    return a.title.localeCompare(b.title);
  });
}

export function mapPersonDetails(
  raw: Record<string, any>,
  lang: Lang,
  enFallback?: Record<string, any>,
  imgCtx?: ImageUrlContext,
) {
  const biography =
    (raw.biography && String(raw.biography).trim()) ||
    (enFallback?.biography && String(enFallback.biography).trim()) ||
    null;

  const castRaw: any[] = (raw.combined_credits?.cast ?? []).filter(
    (c: any) => c.media_type === 'movie' || c.media_type === 'tv',
  );
  const crewRaw: any[] = (raw.combined_credits?.crew ?? []).filter(
    (c: any) => c.media_type === 'movie' || c.media_type === 'tv',
  );

  // Deduplicated total project count across cast & crew
  const allProjectKeys = new Set<string>();
  for (const c of [...castRaw, ...crewRaw]) {
    allProjectKeys.add(`${c.media_type}:${c.id}`);
  }

  // Top known movies & TV for poster carousels (deduplicated, sorted by popularity)
  const seenMovies = new Set<number>();
  const movies = [...castRaw, ...crewRaw]
    .filter((c) => c.media_type === 'movie' && c.poster_path)
    .sort((a, b) => (b.popularity ?? 0) - (a.popularity ?? 0))
    .filter((c) => {
      const id = Number(c.id);
      if (seenMovies.has(id)) return false;
      seenMovies.add(id);
      return true;
    })
    .slice(0, 20)
    .map((item) => mapCard(item, 'movie', imgCtx));

  const seenTv = new Set<number>();
  const tv = [...castRaw, ...crewRaw]
    .filter((c) => c.media_type === 'tv' && c.poster_path)
    .sort((a, b) => (b.popularity ?? 0) - (a.popularity ?? 0))
    .filter((c) => {
      const id = Number(c.id);
      if (seenTv.has(id)) return false;
      seenTv.add(id);
      return true;
    })
    .slice(0, 20)
    .map((item) => mapCard(item, 'tv', imgCtx));

  // Full filmography grouped by department/role
  const acting = dedupeAndSortFilmography(
    castRaw.map((c) => mapFilmographyItem(c, 'character')).filter((x): x is FilmographyEntry => x !== null),
  );
  const directing = dedupeAndSortFilmography(
    crewRaw
      .filter((c) => c.department === 'Directing')
      .map((c) => mapFilmographyItem(c, 'job'))
      .filter((x): x is FilmographyEntry => x !== null),
  );
  const writing = dedupeAndSortFilmography(
    crewRaw
      .filter((c) => c.department === 'Writing')
      .map((c) => mapFilmographyItem(c, 'job'))
      .filter((x): x is FilmographyEntry => x !== null),
  );
  const production = dedupeAndSortFilmography(
    crewRaw
      .filter((c) => c.department === 'Production')
      .map((c) => mapFilmographyItem(c, 'job'))
      .filter((x): x is FilmographyEntry => x !== null),
  );
  const other = dedupeAndSortFilmography(
    crewRaw
      .filter(
        (c) =>
          c.department !== 'Directing' &&
          c.department !== 'Writing' &&
          c.department !== 'Production',
      )
      .map((c) => mapFilmographyItem(c, 'job'))
      .filter((x): x is FilmographyEntry => x !== null),
  );

  return {
    id: Number(raw.id),
    lang,
    imdb_id: raw.imdb_id ?? null,
    name: String(raw.name ?? ''),
    biography,
    birthday: raw.birthday || null,
    deathday: raw.deathday || null,
    place_of_birth: raw.place_of_birth || null,
    total_projects: allProjectKeys.size,
    photo: tmdbImage(raw.profile_path, 'h632', imgCtx),
    movies,
    tv,
    filmography: {
      acting,
      directing,
      writing,
      production,
      other,
    },
  };
}

export function mapCollectionDetails(
  raw: Record<string, any>,
  lang: Lang,
  imgCtx?: ImageUrlContext,
) {
  const parts = [...(raw.parts ?? [])]
    .sort((a, b) => String(a.release_date ?? '9999').localeCompare(String(b.release_date ?? '9999')))
    .map((p) => mapCard(p, 'movie', imgCtx));

  return {
    id: Number(raw.id),
    lang,
    name: String(raw.name ?? ''),
    overview: raw.overview || null,
    images: {
      poster: tmdbImage(raw.poster_path, 'w780', imgCtx),
      backdrop: tmdbImage(raw.backdrop_path, 'w1280', imgCtx),
    },
    parts,
  };
}
