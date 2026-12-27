-- Vixo D1 initial schema: users, custom lists, bookmarks, watch history.
-- Media metadata is NOT stored as a catalog DB; it is served dynamically from TMDB.
-- External IDs (tmdb_id, imdb_id, kp_id) are preserved for future KP/IMDb/torrent integration.

CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  username TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  password_salt TEXT NOT NULL,
  avatar_url TEXT,
  preferred_lang TEXT NOT NULL DEFAULT 'ru',
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS lists (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  slug TEXT,
  name TEXT NOT NULL,
  is_system INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS list_items (
  id TEXT PRIMARY KEY,
  list_id TEXT NOT NULL REFERENCES lists(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  media_type TEXT NOT NULL CHECK(media_type IN ('movie','tv')),
  tmdb_id INTEGER NOT NULL,
  imdb_id TEXT,
  kp_id INTEGER,
  title_ru TEXT,
  title_en TEXT,
  poster_path TEXT,
  year INTEGER,
  added_at INTEGER NOT NULL,
  UNIQUE(list_id, media_type, tmdb_id)
);

CREATE TABLE IF NOT EXISTS watch_history (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  media_type TEXT NOT NULL CHECK(media_type IN ('movie','tv')),
  tmdb_id INTEGER NOT NULL,
  imdb_id TEXT,
  kp_id INTEGER,
  season_number INTEGER,
  episode_number INTEGER,
  position_sec INTEGER NOT NULL DEFAULT 0,
  duration_sec INTEGER NOT NULL DEFAULT 0,
  completed INTEGER NOT NULL DEFAULT 0,
  title_ru TEXT,
  title_en TEXT,
  backdrop_path TEXT,
  poster_path TEXT,
  updated_at INTEGER NOT NULL,
  UNIQUE(user_id, media_type, tmdb_id)
);

CREATE INDEX IF NOT EXISTS idx_lists_user ON lists(user_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_list_items_list ON list_items(list_id, added_at DESC);
CREATE INDEX IF NOT EXISTS idx_list_items_user_media ON list_items(user_id, media_type, tmdb_id);
CREATE INDEX IF NOT EXISTS idx_watch_history_user ON watch_history(user_id, updated_at DESC);
