import express, { Router } from 'express';

import { HttpError } from './http_error.js';
import { detectImageType } from './photo_store.js';

// photoVersion은 사진이 바뀔 때마다 달라지고, 사진이 없으면 NULL이다.
const SELECT_RECORDS = `SELECT r.id, r.activity_id AS activityId, r.activity_name AS activityName,
    r.rating, r.comment, r.duration_minutes AS durationMinutes, r.cost, r.done_on AS doneOn,
    p.file_name AS photoVersion
  FROM activity_records r LEFT JOIN record_photos p ON p.record_id = r.id`;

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
export function recordsRouter({ pool, photoStore }) {
  const router = Router();

  /** 기록에서는 이미 빠진 사진이므로, 지우지 못해도 요청을 실패시키지 않는다. */
  async function removePhoto(name) {
    try {
      await photoStore.remove(name);
    } catch (error) {
      console.error('사진을 지우지 못했습니다:', error.message);
    }
  }

  async function findRecord(id, userId) {
    const [rows] = await pool.execute(
      `${SELECT_RECORDS} WHERE r.id = ? AND r.user_id = ?`,
      [id, userId],
    );
    if (rows.length === 0) throw new HttpError(404, '기록을 찾을 수 없어요.');
    return rows[0];
  }

  router.get('/', async (req, res) => {
    const [records] = await pool.execute(
      `${SELECT_RECORDS} WHERE r.user_id = ? ORDER BY r.done_on DESC, r.id DESC`,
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
    const { photoVersion } = await findRecord(req.params.id, req.user.id);
    // 외래 키를 지원하지 않는 호환 DB에서도 남지 않게 직접 지운다.
    await pool.execute('DELETE FROM record_photos WHERE record_id = ?', [req.params.id]);
    await pool.execute('DELETE FROM activity_records WHERE id = ? AND user_id = ?', [
      req.params.id,
      req.user.id,
    ]);
    if (photoVersion) await removePhoto(photoVersion);
    res.sendStatus(204);
  });

  router.get('/:id/photo', async (req, res) => {
    await findRecord(req.params.id, req.user.id);
    const [[photo]] = await pool.execute(
      'SELECT file_name, content_type FROM record_photos WHERE record_id = ?',
      [req.params.id],
    );
    if (!photo) throw new HttpError(404, '사진이 없어요.');
    const bytes = await photoStore.read(photo.file_name);
    if (!bytes) throw new HttpError(404, '사진이 없어요.');
    res.set({ 'Cache-Control': 'private, no-cache', 'X-Content-Type-Options': 'nosniff' });
    res.type(photo.content_type).send(bytes);
  });

  const readPhoto = express.raw({ type: 'application/octet-stream', limit: '5mb' });
  router.put('/:id/photo', readPhoto, async (req, res) => {
    const { photoVersion: previous } = await findRecord(req.params.id, req.user.id);
    const contentType = Buffer.isBuffer(req.body) ? detectImageType(req.body) : null;
    if (!contentType) throw new HttpError(400, 'JPG, PNG, WebP 사진만 올릴 수 있어요.');

    const fileName = await photoStore.save(req.body);
    try {
      await pool.execute(
        `INSERT INTO record_photos (record_id, file_name, content_type) VALUES (?, ?, ?)
          ON DUPLICATE KEY UPDATE file_name = VALUES(file_name),
            content_type = VALUES(content_type)`,
        [req.params.id, fileName, contentType],
      );
    } catch (error) {
      await removePhoto(fileName);
      throw error;
    }
    if (previous) await removePhoto(previous);
    res.json({ record: await findRecord(req.params.id, req.user.id) });
  });

  router.delete('/:id/photo', async (req, res) => {
    const { photoVersion } = await findRecord(req.params.id, req.user.id);
    await pool.execute('DELETE FROM record_photos WHERE record_id = ?', [req.params.id]);
    if (photoVersion) await removePhoto(photoVersion);
    res.json({ record: await findRecord(req.params.id, req.user.id) });
  });

  router.param('id', (_req, _res, next, id) => {
    if (!/^\d{1,10}$/.test(id)) throw new HttpError(404, '기록을 찾을 수 없어요.');
    next();
  });

  return router;
}
