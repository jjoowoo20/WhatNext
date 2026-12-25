import { randomBytes, randomUUID } from 'node:crypto';

import { Router } from 'express';

import { createToken, toUser } from './auth.js';
import { deleteUser } from './delete_user.js';
import { DEMO_EMAIL_DOMAIN } from './demo_email.js';
import { DEMO_FAVORITES, DEMO_RECORDS } from './demo_data.js';
import { HttpError } from './http_error.js';

const LIFETIME_HOURS = 24;
const MAX_DEMO_USERS = 500;
const CLEANUP_BATCH = 20;
const DAY_MS = 24 * 60 * 60 * 1000;

const isoDate = (daysAgo) => new Date(Date.now() - daysAgo * DAY_MS).toISOString().slice(0, 10);

/**
 * 가입하지 않고 둘러보는 임시 계정을 만든다.
 * 서로의 기록을 망가뜨리지 않도록 계정을 공유하지 않고 사람마다 새로 만든다.
 */
export function demoRouter({ pool, jwtSecret, photoStore }) {
  const router = Router();

  router.post('/', async (_req, res) => {
    await removeExpired();
    const [[{ count }]] = await pool.execute(
      'SELECT COUNT(*) AS count FROM users WHERE email LIKE ?',
      [`%${DEMO_EMAIL_DOMAIN}`],
    );
    if (count >= MAX_DEMO_USERS) {
      throw new HttpError(503, '지금 체험하는 사람이 많아요. 잠시 후 다시 시도해 주세요.');
    }

    const email = randomUUID() + DEMO_EMAIL_DOMAIN;
    const nickname = '게스트';
    // bcrypt 해시가 아니므로 어떤 비밀번호로도 로그인할 수 없다.
    const passwordHash = `demo:${randomBytes(16).toString('hex')}`;
    const id = await createDemoUser({ email, nickname, passwordHash });
    res.status(201).json({
      token: createToken({ userId: id, passwordHash }, jwtSecret, `${LIFETIME_HOURS}h`),
      user: toUser({ id, email, nickname }),
    });
  });

  async function createDemoUser({ email, nickname, passwordHash }) {
    const connection = await pool.getConnection();
    try {
      await connection.beginTransaction();
      const [{ insertId }] = await connection.execute(
        'INSERT INTO users (email, password_hash, nickname) VALUES (?, ?, ?)',
        [email, passwordHash, nickname],
      );
      await connection.query(
        `INSERT INTO activity_records
          (user_id, activity_id, activity_name, rating, comment, duration_minutes, cost, done_on)
          VALUES ?`,
        [
          DEMO_RECORDS.map((r) => [
            insertId,
            r.activityId,
            r.activityName,
            r.rating,
            r.comment,
            r.durationMinutes,
            r.cost,
            isoDate(r.daysAgo),
          ]),
        ],
      );
      await connection.query('INSERT INTO favorites (user_id, activity_id) VALUES ?', [
        DEMO_FAVORITES.map((activityId) => [insertId, activityId]),
      ]);
      await connection.commit();
      return insertId;
    } catch (error) {
      await connection.rollback();
      throw error;
    } finally {
      connection.release();
    }
  }

  /** 따로 예약 작업을 두지 않고, 새 체험이 시작될 때 지난 계정을 조금씩 지운다. */
  async function removeExpired() {
    try {
      const [expired] = await pool.execute(
        `SELECT id FROM users
          WHERE email LIKE ? AND created_at < NOW() - INTERVAL ${LIFETIME_HOURS} HOUR
          ORDER BY id LIMIT ${CLEANUP_BATCH}`,
        [`%${DEMO_EMAIL_DOMAIN}`],
      );
      for (const { id } of expired) await deleteUser({ pool, photoStore }, id);
    } catch (error) {
      // 정리에 실패해도 새 체험은 시작할 수 있어야 한다.
      console.error('지난 체험 계정을 지우지 못했습니다:', error.message);
    }
  }

  return router;
}
