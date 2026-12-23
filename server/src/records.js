import { Router } from 'express';

import { HttpError } from './http_error.js';

const COLUMNS = `id, activity_id AS activityId, activity_name AS activityName, rating, comment,
  duration_minutes AS durationMinutes, cost, done_on AS doneOn`;

function readInteger(body, key, { min, max, message }) {
  const value = body?.[key];
  if (!Number.isInteger(value) || value < min || value > max) throw new HttpError(400, message);
  return value;
}

function isRealDate(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const date = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(date.getTime()) && date.toISOString().startsWith(value);
}

function readActivity(body) {
  const id = body?.activityId ?? null;
  if (id !== null && (typeof id !== 'string' || !/^\w{1,50}$/.test(id))) {
    throw new HttpError(400, '활동 정보를 확인해 주세요.');
  }
  const name = typeof body?.activityName === 'string' ? body.activityName.trim() : '';
  if (name.length < 1 || name.length > 30) {
    throw new HttpError(400, '활동 이름은 1~30자여야 해요.');
  }
  return { id, name };
}

function readReview(body) {
  const comment = typeof body?.comment === 'string' ? body.comment.trim() : '';
  if (comment.length > 200) throw new HttpError(400, '후기는 200자까지 쓸 수 있어요.');
  if (!isRealDate(body?.doneOn) || body.doneOn < '2000-01-01') {
    throw new HttpError(400, '날짜를 확인해 주세요.');
  }
  return {
    rating: readInteger(body, 'rating', { min: 1, max: 5, message: '별점을 골라 주세요.' }),
    comment,
    durationMinutes: readInteger(body, 'durationMinutes', {
      min: 1,
      max: 1440,
      message: '소요 시간은 1~1440분으로 입력해 주세요.',
    }),
    cost: readInteger(body, 'cost', {
      min: 0,
      max: 10_000_000,
      message: '지출 금액을 확인해 주세요.',
    }),
    doneOn: body.doneOn,
  };
}

/** requireUser 뒤에 연결한다. 모든 쿼리는 로그인한 사용자의 기록으로 제한한다. */
export function recordsRouter({ pool }) {
  const router = Router();

  async function findRecord(id, userId) {
    const [rows] = await pool.execute(
      `SELECT ${COLUMNS} FROM activity_records WHERE id = ? AND user_id = ?`,
      [id, userId],
    );
    if (rows.length === 0) throw new HttpError(404, '기록을 찾을 수 없어요.');
    return rows[0];
  }

  router.get('/', async (req, res) => {
    const [records] = await pool.execute(
      `SELECT ${COLUMNS} FROM activity_records WHERE user_id = ? ORDER BY done_on DESC, id DESC`,
      [req.user.id],
    );
    res.json({ records });
  });

  router.post('/', async (req, res) => {
    const activity = readActivity(req.body);
    const review = readReview(req.body);
    const [result] = await pool.execute(
      `INSERT INTO activity_records
        (user_id, activity_id, activity_name, rating, comment, duration_minutes, cost, done_on)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        req.user.id,
        activity.id,
        activity.name,
        review.rating,
        review.comment,
        review.durationMinutes,
        review.cost,
        review.doneOn,
      ],
    );
    res.status(201).json({ record: await findRecord(result.insertId, req.user.id) });
  });

  // 어떤 활동이었는지는 바꾸지 않고 후기 내용만 고친다.
  router.put('/:id', async (req, res) => {
    const review = readReview(req.body);
    await pool.execute(
      `UPDATE activity_records
        SET rating = ?, comment = ?, duration_minutes = ?, cost = ?, done_on = ?
        WHERE id = ? AND user_id = ?`,
      [
        review.rating,
        review.comment,
        review.durationMinutes,
        review.cost,
        review.doneOn,
        req.params.id,
        req.user.id,
      ],
    );
    res.json({ record: await findRecord(req.params.id, req.user.id) });
  });

  router.delete('/:id', async (req, res) => {
    const [result] = await pool.execute(
      'DELETE FROM activity_records WHERE id = ? AND user_id = ?',
      [req.params.id, req.user.id],
    );
    if (result.affectedRows === 0) throw new HttpError(404, '기록을 찾을 수 없어요.');
    res.sendStatus(204);
  });

  router.param('id', (_req, _res, next, id) => {
    if (!/^\d{1,10}$/.test(id)) throw new HttpError(404, '기록을 찾을 수 없어요.');
    next();
  });

  return router;
}
