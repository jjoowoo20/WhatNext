import { Router } from 'express';

import { HttpError } from './http_error.js';

function readCoordinate(value, limit) {
  const number = typeof value === 'string' && value !== '' ? Number(value) : NaN;
  if (!Number.isFinite(number) || Math.abs(number) > limit) {
    throw new HttpError(400, '위치를 확인해 주세요.');
  }
  return number;
}

/** API 키가 앱에 노출되지 않도록 서버가 장소 검색을 대신한다. */
export function placesRouter({ searchPlaces }) {
  const router = Router();

  router.get('/', async (req, res) => {
    const query = typeof req.query.query === 'string' ? req.query.query.trim() : '';
    if (query.length < 1 || query.length > 30) {
      throw new HttpError(400, '검색어를 확인해 주세요.');
    }
    const places = await searchPlaces({
      query,
      latitude: readCoordinate(req.query.latitude, 90),
      longitude: readCoordinate(req.query.longitude, 180),
    });
    res.json({ places });
  });

  return router;
}
