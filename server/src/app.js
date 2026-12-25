import express from 'express';
import { rateLimit } from 'express-rate-limit';

import { accountRouter } from './account.js';
import { authRouter, requireUser } from './auth.js';
import { demoRouter } from './demo.js';
import { favoritesRouter } from './favorites.js';
import { HttpError } from './http_error.js';
import { placesRouter } from './places.js';
import { recordsRouter } from './records.js';

// 개발 중 Flutter 웹은 매번 다른 localhost 포트에서 열린다.
const LOCAL_ORIGIN = /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

function allowLocalWeb(req, res, next) {
  const origin = req.get('Origin');
  res.vary('Origin');
  if (origin && LOCAL_ORIGIN.test(origin)) {
    res.set({
      'Access-Control-Allow-Origin': origin,
      'Access-Control-Allow-Headers': 'Authorization, Content-Type',
      'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE',
    });
  }
  if (req.method === 'OPTIONS') return res.sendStatus(204);
  next();
}

/** 한 주소에서 오는 요청 횟수를 제한한다. 학교처럼 여럿이 한 주소를 쓰는 곳도 고려한다. */
function limit(windowMinutes, max) {
  return rateLimit({
    windowMs: windowMinutes * 60_000,
    limit: max,
    standardHeaders: 'draft-8',
    legacyHeaders: false,
    handler: () => {
      throw new HttpError(429, '요청이 너무 많아요. 잠시 후 다시 시도해 주세요.');
    },
  });
}

export function createApp({
  pool,
  jwtSecret,
  searchPlaces,
  photoStore,
  webRoot,
  trustProxy = 0,
  authLimit = 200,
  demoLimit = 30,
  version = null,
}) {
  const app = express();
  app.set('trust proxy', trustProxy);
  app.disable('x-powered-by');
  app.use(allowLocalWeb);
  app.use(express.json());

  // 호스팅이 서버가 살아 있는지 확인하는 주소. version으로 어떤 배포가 떠 있는지 알 수 있다.
  app.get('/healthz', (_req, res) => {
    res.json({ ok: true, version });
  });

  app.use('/auth/demo', limit(15, demoLimit), demoRouter({ pool, jwtSecret, photoStore }));
  app.use('/auth', limit(15, authLimit), authRouter({ pool, jwtSecret }));

  const signedIn = requireUser({ pool, jwtSecret });
  app.use(
    '/me',
    signedIn,
    accountRouter({ pool, jwtSecret, photoStore, limitAttempts: limit(15, authLimit) }),
  );
  app.use('/places', limit(1, 120), placesRouter({ searchPlaces }));
  app.use('/favorites', signedIn, favoritesRouter({ pool }));
  app.use('/records', signedIn, recordsRouter({ pool, photoStore }));

  // 빌드한 웹앱이 있으면 함께 보여준다. 없으면 아래 404로 넘어간다.
  if (webRoot) app.use(express.static(webRoot));

  app.use(() => {
    throw new HttpError(404, '없는 주소예요.');
  });

  app.use((error, _req, res, _next) => {
    if (error instanceof HttpError) {
      return res.status(error.status).json({ error: error.message });
    }
    if (error.status === 413) {
      return res.status(413).json({ error: '파일이 너무 커요. 사진은 5MB까지 올릴 수 있어요.' });
    }
    if (error.status >= 400 && error.status < 500) {
      return res.status(error.status).json({ error: '요청 형식이 올바르지 않아요.' });
    }
    console.error(error);
    res.status(500).json({ error: '서버에 문제가 생겼어요. 잠시 후 다시 시도해 주세요.' });
  });

  return app;
}
