import bcrypt from 'bcryptjs';
import { Router } from 'express';

import { createToken, hashNewPassword, readString } from './auth.js';
import { HttpError } from './http_error.js';

/** 로그인한 사용자가 자기 계정을 관리한다. requireUser 뒤에 연결한다. */
export function accountRouter({ pool, jwtSecret, photoStore, limitAttempts }) {
  const router = Router();

  /** 로그인된 기기를 남이 만지더라도 중요한 일은 비밀번호를 알아야 할 수 있다. */
  async function checkPassword(userId, password) {
    const [[row]] = await pool.execute('SELECT password_hash FROM users WHERE id = ?', [userId]);
    if (!row || !(await bcrypt.compare(password, row.password_hash))) {
      // 401은 앱이 로그아웃하는 신호이므로 쓰지 않는다.
      throw new HttpError(403, '지금 비밀번호가 맞지 않아요.');
    }
  }

  router.get('/', (req, res) => {
    res.json({ user: req.user });
  });

  // 다른 기기의 로그인은 모두 풀리고, 이 기기는 새 토큰으로 이어 간다.
  router.put('/password', limitAttempts, async (req, res) => {
    const currentPassword = readString(req.body, 'currentPassword');
    const newPassword = readString(req.body, 'newPassword');
    await checkPassword(req.user.id, currentPassword);
    if (newPassword === currentPassword) {
      throw new HttpError(400, '지금과 다른 비밀번호를 입력해 주세요.');
    }
    const passwordHash = await hashNewPassword(newPassword);
    await pool.execute('UPDATE users SET password_hash = ? WHERE id = ?', [
      passwordHash,
      req.user.id,
    ]);
    res.json({
      token: createToken({ userId: req.user.id, passwordHash }, jwtSecret),
      user: req.user,
    });
  });

  router.post('/deletion', limitAttempts, async (req, res) => {
    const userId = req.user.id;
    await checkPassword(userId, readString(req.body, 'password'));

    const photos = await deleteUser(userId);
    for (const name of photos) {
      try {
        await photoStore.remove(name);
      } catch (error) {
        // 계정은 이미 지워졌으므로 나머지 사진도 계속 지운다.
        console.error('탈퇴한 사용자의 사진을 지우지 못했습니다:', name, error.message);
      }
    }
    res.sendStatus(204);
  });

  /** 사용자의 모든 데이터를 한꺼번에 지우고, 지워야 할 사진 이름을 돌려준다. */
  async function deleteUser(userId) {
    const connection = await pool.getConnection();
    try {
      await connection.beginTransaction();
      const [photos] = await connection.execute(
        `SELECT p.file_name FROM record_photos p
          JOIN activity_records r ON r.id = p.record_id WHERE r.user_id = ?`,
        [userId],
      );
      // 외래 키를 지원하지 않는 호환 DB에서도 남지 않게 하나씩 지운다.
      await connection.execute(
        `DELETE FROM record_photos
          WHERE record_id IN (SELECT id FROM activity_records WHERE user_id = ?)`,
        [userId],
      );
      await connection.execute('DELETE FROM activity_records WHERE user_id = ?', [userId]);
      await connection.execute('DELETE FROM favorites WHERE user_id = ?', [userId]);
      await connection.execute('DELETE FROM users WHERE id = ?', [userId]);
      await connection.commit();
      return photos.map((photo) => photo.file_name);
    } catch (error) {
      await connection.rollback();
      throw error;
    } finally {
      connection.release();
    }
  }

  return router;
}
