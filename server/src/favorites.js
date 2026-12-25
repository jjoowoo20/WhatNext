import { Router } from 'express';

import { HttpError } from './http_error.js';

/** requireUser 뒤에 연결한다. 활동 정보는 앱에 있으므로 id만 저장한다. */
export function favoritesRouter({ pool }) {
  const router = Router();

  router.param('activityId', (_req, _res, next, activityId) => {
    if (!/^\w{1,50}$/.test(activityId)) throw new HttpError(400, '활동 정보를 확인해 주세요.');
    next();
  });

  router.get('/', async (req, res) => {
    const [rows] = await pool.execute(
      'SELECT activity_id FROM favorites WHERE user_id = ? ORDER BY created_at DESC, activity_id',
      [req.user.id],
    );
    res.json({ activityIds: rows.map((row) => row.activity_id) });
  });

  // 추가와 삭제 모두 여러 번 보내도 결과가 같다.
  router.put('/:activityId', async (req, res) => {
    await pool.execute(
      `INSERT INTO favorites (user_id, activity_id) VALUES (?, ?)
        ON DUPLICATE KEY UPDATE activity_id = activity_id`,
      [req.user.id, req.params.activityId],
    );
    res.sendStatus(204);
  });

  router.delete('/:activityId', async (req, res) => {
    await pool.execute('DELETE FROM favorites WHERE user_id = ? AND activity_id = ?', [
      req.user.id,
      req.params.activityId,
    ]);
    res.sendStatus(204);
  });

  return router;
}
