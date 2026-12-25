import bcrypt from 'bcryptjs';
import { Router } from 'express';

import { createToken, hashNewPassword, readString } from './auth.js';
import { deleteUser } from './delete_user.js';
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

    await deleteUser({ pool, photoStore }, userId);
    res.sendStatus(204);
  });

  return router;
}
