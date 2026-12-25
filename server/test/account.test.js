import assert from 'node:assert/strict';
import { test } from 'node:test';

import { startTestServer } from '../test_support/harness.js';

const server = startTestServer();
const { request } = server;

const password = 'password-1';
const signUp = async (email) =>
  (await request('POST', '/auth/signup', { body: { email, password, nickname: '테스터' } })).body
    .token;
const login = (email, pw) => request('POST', '/auth/login', { body: { email, password: pw } });

test('비밀번호를 바꾸면 새 비밀번호와 새 토큰만 쓸 수 있다', async () => {
  const thisDevice = await signUp('a@example.com');
  const otherDevice = (await login('a@example.com', password)).body.token;

  const changed = await request('PUT', '/me/password', {
    token: thisDevice,
    body: { currentPassword: password, newPassword: 'password-2' },
  });
  assert.equal(changed.status, 200);

  assert.equal((await request('GET', '/me', { token: changed.body.token })).status, 200);
  assert.equal((await request('GET', '/me', { token: otherDevice })).status, 401);
  assert.equal((await request('GET', '/me', { token: thisDevice })).status, 401);
  assert.equal((await login('a@example.com', password)).status, 401);
  assert.equal((await login('a@example.com', 'password-2')).status, 200);
});

test('비밀번호 변경의 잘못된 입력을 거절하고 기존 비밀번호를 유지한다', async () => {
  const token = await signUp('a@example.com');
  const cases = [
    [{ currentPassword: 'wrong-password', newPassword: 'password-2' }, 403],
    [{ newPassword: 'password-2' }, 403],
    [{ currentPassword: password, newPassword: 'short' }, 400],
    [{ currentPassword: password, newPassword: password }, 400],
    [{ currentPassword: password, newPassword: '가'.repeat(25) }, 400],
  ];
  for (const [body, status] of cases) {
    const res = await request('PUT', '/me/password', { token, body });
    assert.equal(res.status, status, JSON.stringify(body));
  }
  assert.equal((await request('GET', '/me', { token })).status, 200);
  assert.equal((await login('a@example.com', password)).status, 200);
});

test('탈퇴하면 그 사용자의 데이터만 모두 지운다', async () => {
  const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);
  const tokens = [await signUp('leaving@example.com'), await signUp('staying@example.com')];
  for (const token of tokens) {
    const { body } = await request('POST', '/records', {
      token,
      body: {
        activityName: '볼링',
        rating: 5,
        durationMinutes: 60,
        cost: 0,
        doneOn: '2026-12-20',
      },
    });
    await fetch(`${server.baseUrl}/records/${body.record.id}/photo`, {
      method: 'PUT',
      headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/octet-stream' },
      body: jpeg,
    });
    await request('PUT', '/favorites/walk', { token });
  }
  const [leaving, staying] = tokens;

  const wrong = await request('POST', '/me/deletion', { token: leaving, body: { password: 'no' } });
  assert.equal(wrong.status, 403);
  assert.equal((await server.storedPhotos()).length, 2);

  const deleted = await request('POST', '/me/deletion', { token: leaving, body: { password } });
  assert.equal(deleted.status, 204);

  for (const table of ['users', 'activity_records', 'record_photos', 'favorites']) {
    const [[{ count }]] = await server.pool.query(`SELECT COUNT(*) AS count FROM ${table}`);
    assert.equal(count, 1, table);
  }
  assert.equal((await server.storedPhotos()).length, 1);
  assert.equal((await request('GET', '/me', { token: leaving })).status, 401);
  assert.equal((await login('leaving@example.com', password)).status, 401);
  assert.equal((await request('GET', '/records', { token: staying })).body.records.length, 1);

  // 같은 이메일로 다시 가입할 수 있고, 예전 기록은 보이지 않는다.
  const again = await signUp('leaving@example.com');
  assert.deepEqual((await request('GET', '/records', { token: again })).body.records, []);
});

test('로그인하지 않으면 계정을 바꾸거나 지울 수 없다', async () => {
  assert.equal((await request('PUT', '/me/password', { body: {} })).status, 401);
  assert.equal((await request('POST', '/me/deletion', { body: {} })).status, 401);
});
