import { createHash } from 'node:crypto';

import bcrypt from 'bcryptjs';
import { Router } from 'express';
import jwt from 'jsonwebtoken';

import { isDemoEmail } from './demo_email.js';
import { HttpError } from './http_error.js';

const BCRYPT_ROUNDS = 10;
const TOKEN_LIFETIME = '30d';
const ALGORITHM = 'HS256';

// 없는 이메일이어도 비밀번호 비교를 수행해, 응답 시간으로 가입 여부를 알 수 없게 한다.
const dummyHash = bcrypt.hashSync('no-such-user', BCRYPT_ROUNDS);

export function readString(body, key) {
  const value = body?.[key];
  return typeof value === 'string' ? value : '';
}

const readEmail = (body) => readString(body, 'email').trim().toLowerCase();

export function toUser(row) {
  return {
    id: row.id,
    email: row.email,
    nickname: row.nickname,
    isDemo: isDemoEmail(row.email),
  };
}

/** 규칙에 맞는 비밀번호인지 확인하고 저장할 해시를 만든다. */
export async function hashNewPassword(password) {
  if (password.length < 8) {
    throw new HttpError(400, '비밀번호는 8자 이상이어야 해요.');
  }
  // bcrypt는 72바이트 뒤를 무시하므로 그보다 길면 받지 않는다.
  if (Buffer.byteLength(password) > 72) {
    throw new HttpError(400, '비밀번호가 너무 길어요.');
  }
  return bcrypt.hash(password, BCRYPT_ROUNDS);
}

/** 비밀번호가 바뀌면 달라지는 값. 토큰에 넣어 두면 예전 토큰을 가려낼 수 있다. */
function passwordStamp(passwordHash) {
  return createHash('sha256').update(passwordHash).digest('hex').slice(0, 16);
}

export function createToken({ userId, passwordHash }, secret, expiresIn = TOKEN_LIFETIME) {
  return jwt.sign({ stamp: passwordStamp(passwordHash) }, secret, {
    subject: String(userId),
    expiresIn,
    algorithm: ALGORITHM,
  });
}

/** 로그인한 요청만 통과시키고 req.user를 채운다. */
export function requireUser({ pool, jwtSecret }) {
  return async (req, _res, next) => {
    const token = req.get('Authorization')?.match(/^Bearer (.+)$/)?.[1];
    let claims;
    try {
      claims = jwt.verify(token ?? '', jwtSecret, { algorithms: [ALGORITHM] });
    } catch {
      throw new HttpError(401, '다시 로그인해 주세요.');
    }
    const [[row]] = await pool.execute(
      'SELECT id, email, nickname, password_hash FROM users WHERE id = ?',
      [claims.sub],
    );
    // 비밀번호를 바꾸면 그 전에 발급한 토큰은 모두 쓸 수 없다.
    if (!row || claims.stamp !== passwordStamp(row.password_hash)) {
      throw new HttpError(401, '다시 로그인해 주세요.');
    }
    req.user = toUser(row);
    next();
  };
}

export function authRouter({ pool, jwtSecret }) {
  const router = Router();

  router.post('/signup', async (req, res) => {
    const email = readEmail(req.body);
    const nickname = readString(req.body, 'nickname').trim();

    if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || isDemoEmail(email)) {
      throw new HttpError(400, '이메일 형식을 확인해 주세요.');
    }
    if (nickname.length < 1 || nickname.length > 20) {
      throw new HttpError(400, '닉네임은 1~20자로 입력해 주세요.');
    }

    const passwordHash = await hashNewPassword(readString(req.body, 'password'));
    let id;
    try {
      const [result] = await pool.execute(
        'INSERT INTO users (email, password_hash, nickname) VALUES (?, ?, ?)',
        [email, passwordHash, nickname],
      );
      id = result.insertId;
    } catch (error) {
      if (error.code === 'ER_DUP_ENTRY') throw new HttpError(409, '이미 가입된 이메일이에요.');
      throw error;
    }
    res.status(201).json({
      token: createToken({ userId: id, passwordHash }, jwtSecret),
      user: toUser({ id, email, nickname }),
    });
  });

  router.post('/login', async (req, res) => {
    const [[row]] = await pool.execute(
      'SELECT id, email, nickname, password_hash FROM users WHERE email = ?',
      [readEmail(req.body)],
    );
    const matches = await bcrypt.compare(
      readString(req.body, 'password'),
      row?.password_hash ?? dummyHash,
    );
    if (!row || !matches) {
      throw new HttpError(401, '이메일 또는 비밀번호가 맞지 않아요.');
    }
    res.json({
      token: createToken({ userId: row.id, passwordHash: row.password_hash }, jwtSecret),
      user: toUser(row),
    });
  });

  return router;
}
