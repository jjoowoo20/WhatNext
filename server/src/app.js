import express from 'express';

import { authRouter, requireUser } from './auth.js';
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

export function createApp({ pool, jwtSecret, searchPlaces, photoStore, webRoot }) {
  const app = express();
  app.disable('x-powered-by');
  app.use(allowLocalWeb);
  app.use(express.json());

  app.use('/auth', authRouter({ pool, jwtSecret }));

  const signedIn = requireUser({ pool, jwtSecret });
  app.get('/me', signedIn, (req, res) => {
    res.json({ user: req.user });
  });
  app.use('/places', placesRouter({ searchPlaces }));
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
