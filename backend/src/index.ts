import { Hono } from 'hono';
import { cors } from 'hono/cors';

import type { Env } from './types/env';
import { rateLimit } from './lib/rate_limit';
import { TmdbError } from './lib/tmdb';
import { mediaRoutes } from './routes/media';

const app = new Hono<{ Bindings: Env }>();

// Security headers + anti-crawler headers on every response
app.use('*', async (c, next) => {
  if (c.req.method !== 'GET' && c.req.method !== 'OPTIONS' && c.req.method !== 'HEAD') {
    return c.json({ error: 'Method not allowed' }, 405);
  }
  await next();
  c.header('X-Content-Type-Options', 'nosniff');
  c.header('X-Robots-Tag', 'noindex, nofollow');
  c.header('Referrer-Policy', 'no-referrer');
});

app.use(
  '*',
  cors({
    origin: '*',
    allowMethods: ['GET', 'OPTIONS'],
    allowHeaders: ['Content-Type', 'Accept-Language'],
  }),
);

// Global per-IP rate limit: 60 req/min (normal app usage is ~5-10 req/min)
app.use(
  '/v1/*',
  rateLimit({ keyPrefix: 'global', maxRequests: 60, windowMs: 60_000 }),
);

app.get('/v1/health', (c) => {
  return c.json({
    service: 'vixo-api',
    status: 'ok',
    tmdb_configured: Boolean(c.env.TMDB_TOKEN || c.env.TMDB_API_KEY),
    supported_langs: ['ru', 'en'],
  });
});

app.route('/v1', mediaRoutes);

app.notFound((c) => c.json({ error: 'Not found' }, 404));

app.onError((err, c) => {
  if (err instanceof TmdbError) {
    console.error(
      JSON.stringify({
        level: 'error',
        source: 'tmdb',
        status: err.status,
        message: err.message,
      }),
    );
    return c.json(
      { error: err.message },
      err.status as 400 | 401 | 404 | 429 | 500 | 502 | 503,
    );
  }

  console.error(
    JSON.stringify({ level: 'error', source: 'worker', message: err.message }),
  );
  return c.json({ error: 'Internal server error' }, 500);
});

export default app;
