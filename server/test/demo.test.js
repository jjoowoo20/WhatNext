import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';

import { DEMO_FAVORITES, DEMO_RECORDS } from '../src/demo_data.js';
import { startTestServer } from '../test_support/harness.js';

const server = startTestServer();
const { request } = server;
const startDemo = async () => (await request('POST', '/auth/demo')).body;

test('채워 둔 기록이 앱의 활동과 일치한다', async () => {
  const file = new URL('../../assets/data/activities.json', import.meta.url);
  const names = new Map(JSON.parse(await readFile(file, 'utf8')).map((a) => [a.id, a.name]));
  for (const r of DEMO_RECORDS) assert.equal(r.activityName, names.get(r.activityId));
  for (const id of DEMO_FAVORITES) assert.ok(names.has(id), id);
});

test('가입 없이 기록이 채워진 계정으로 시작한다', async () => {
  const { token, user } = await startDemo();
  assert.equal(user.isDemo, true);
  assert.equal((await request('GET', '/me', { token })).body.user.isDemo, true);

  const { records } = (await request('GET', '/records', { token })).body;
  assert.equal(records.length, DEMO_RECORDS.length);
  const today = new Date().toISOString().slice(0, 10);
  assert.ok(records.every((r) => r.doneOn < today));
  const { activityIds } = (await request('GET', '/favorites', { token })).body;
  assert.deepEqual(activityIds.sort(), [...DEMO_FAVORITES].sort());
});

test('체험하는 사람끼리 서로 영향을 주지 않는다', async () => {
  const [a, b] = [await startDemo(), await startDemo()];
  const { records } = (await request('GET', '/records', { token: a.token })).body;
  await request('DELETE', `/records/${records[0].id}`, { token: a.token });

  const count = async (token) =>
    (await request('GET', '/records', { token })).body.records.length;
  assert.equal(await count(a.token), DEMO_RECORDS.length - 1);
  assert.equal(await count(b.token), DEMO_RECORDS.length);
});

test('체험 계정에는 비밀번호로 로그인할 수 없다', async () => {
  const { user } = await startDemo();
  const [[row]] = await server.pool.query('SELECT password_hash FROM users');
  for (const password of ['', row.password_hash]) {
    const res = await request('POST', '/auth/login', { body: { email: user.email, password } });
    assert.equal(res.status, 401);
  }
});

test('하루가 지난 체험 계정만 지운다', async () => {
  const old = await startDemo();
  const recent = await startDemo();
  const { body: member } = await request('POST', '/auth/signup', {
    body: { email: 'member@example.com', password: 'password-1', nickname: '회원' },
  });
  await server.pool.query(
    'UPDATE users SET created_at = NOW() - INTERVAL 25 HOUR WHERE id IN (?, ?)',
    [old.user.id, member.user.id],
  );

  await startDemo();
  assert.equal((await request('GET', '/me', { token: old.token })).status, 401);
  assert.equal((await request('GET', '/me', { token: recent.token })).status, 200);
  assert.equal((await request('GET', '/me', { token: member.token })).status, 200);
  const [[{ count }]] = await server.pool.query(
    'SELECT COUNT(*) AS count FROM activity_records WHERE user_id = ?',
    [old.user.id],
  );
  assert.equal(count, 0);
});
