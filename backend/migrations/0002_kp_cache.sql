-- Permanent TMDB/IMDb -> Kinopoisk ID cache in Vixo D1 database.
CREATE TABLE IF NOT EXISTS kp_cache (
  media_type TEXT NOT NULL,
  tmdb_id INTEGER NOT NULL,
  imdb_id TEXT,
  kp_id INTEGER NOT NULL,
  source TEXT NOT NULL DEFAULT 'kinoapi',
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (media_type, tmdb_id)
);

CREATE INDEX IF NOT EXISTS idx_kp_cache_imdb ON kp_cache (imdb_id)
  WHERE imdb_id IS NOT NULL;
