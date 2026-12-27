export type Lang = 'ru' | 'en';
export type MediaType = 'movie' | 'tv';
export type ImageProxyMode = 'wsrv' | 'self';

export interface Env {
  DB?: D1Database;
  /** TMDB v4 Read Access Token (preferred) */
  TMDB_TOKEN?: string;
  /** TMDB v3 API Key (fallback) */
  TMDB_API_KEY?: string;
  /** Image delivery mode: 'wsrv' (default, 0 Worker quota) or 'self' (/v1/img proxy) */
  IMAGE_PROXY_MODE?: ImageProxyMode;
  /** KinoAPI Bearer token for tmdb/imdb -> kp_id resolution */
  KINOAPI_KEY?: string;
  /** Kinopoisk GraphQL OAuth token for HLS trailers */
  KP_TRAILER_OAUTH?: string;
}
