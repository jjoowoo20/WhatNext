import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { test } from 'node:test';

import jwt from 'jsonwebtoken';

import { startTestServer } from '../test_support/harness.js';

const server = startTestServer();
const { request, jwtSecret } = server;

const account = { email: 'tester@example.com', password: 'password-1', nickname: '테스터😀' };

test('가입하고 로그인해 내 정보를 볼 수 있다', async () => {
  const signup = await request('POST', '/auth/signup', { body: account });
  assert.equal(signup.status, 201);

  const login = await request('POST', '/auth/login', {
    body: { email: ' Tester@Example.com ', password: account.password },
  });
  assert.equal(login.status, 200);

  for (const { token } of [signup.body, login.body]) {
    const me = await request('GET', '/me', { token });
    assert.equal(me.status, 200);
    assert.equal(me.body.user.email, account.email);
    assert.equal(me.body.user.nickname, account.nickname);
    assert.deepEqual(Object.keys(me.body.user).sort(), ['email', 'id', 'isDemo', 'nickname']);
  }
});

test('비밀번호는 원문으로 저장하지 않는다', async () => {
  await request('POST', '/auth/signup', { body: account });
  const [[row]] = await server.pool.query('SELECT password_hash FROM users');
  assert.match(row.password_hash, /^\$2[aby]\$/);
});

test('이미 가입된 이메일은 대소문자가 달라도 거절한다', async () => {
  await request('POST', '/auth/signup', { body: account });
  const again = await request('POST', '/auth/signup', {
    body: { ...account, email: 'TESTER@example.com' },
  });
  assert.equal(again.status, 409);
});

test('잘못된 가입 정보를 거절한다', async () => {
  const invalid = [
    { email: 'not-an-email' },
    { email: 'fake@demo.invalid' },
    { email: { a: 1 } },
    { password: 'short' },
    { password: '가'.repeat(25) },
    { nickname: '   ' },
    { nickname: 'a'.repeat(21) },
  ];
  for (const change of invalid) {
    const res = await request('POST', '/auth/signup', { body: { ...account, ...change } });
    assert.equal(res.status, 400, JSON.stringify(change));
  }
  const broken = await request('POST', '/auth/signup', { body: '{' });
  assert.equal(broken.status, 400);
});

test('틀린 비밀번호와 없는 이메일은 같은 응답을 준다', async () => {
  await request('POST', '/auth/signup', { body: account });
  const wrongPassword = await request('POST', '/auth/login', {
    body: { ...account, password: 'password-2' },
  });
  const unknownEmail = await request('POST', '/auth/login', {
    body: { ...account, email: 'nobody@example.com' },
  });
  assert.equal(wrongPassword.status, 401);
  assert.deepEqual(wrongPassword, unknownEmail);
});

test('유효하지 않은 토큰을 거절한다', async () => {
  const { body } = await request('POST', '/auth/signup', { body: account });
  const subject = String(body.user.id);
  const [[{ password_hash: hash }]] = await server.pool.query('SELECT password_hash FROM users');
  const stamp = createHash('sha256').update(hash).digest('hex').slice(0, 16);
  const tokens = [
    undefined,
    'garbage',
    jwt.sign({ stamp }, 'other-secret', { subject }),
    jwt.sign({ stamp }, jwtSecret, { subject, expiresIn: -1 }),
    jwt.sign({ stamp }, '', { subject, algorithm: 'none' }),
    jwt.sign({}, jwtSecret, { subject }),
  ];
  for (const token of tokens) {
    assert.equal((await request('GET', '/me', { token })).status, 401);
  }

  await server.pool.query('DELETE FROM users');
  assert.equal((await request('GET', '/me', { token: body.token })).status, 401);
});

test('로컬 웹에서 온 요청만 CORS를 허용한다', async () => {
  const originHeader = async (origin) =>
    (await fetch(`${server.baseUrl}/me`, { headers: { Origin: origin } })).headers.get(
      'Access-Control-Allow-Origin',
    );
  assert.equal(await originHeader('http://localhost:5123'), 'http://localhost:5123');
  assert.equal(await originHeader('https://localhost.evil.example'), null);
});
