import assert from 'node:assert/strict';
import { test } from 'node:test';

import { startTestServer } from '../test_support/harness.js';

const server = startTestServer();

async function signUp(email) {
  const { body } = await server.request('POST', '/auth/signup', {
    body: { email, password: 'password-1', nickname: '테스터' },
  });
  return body.token;
}

const record = {
  activityId: 'bowling',
  activityName: '볼링장 가기',
  rating: 5,
  comment: '재밌었다 🎳',
  durationMinutes: 90,
  cost: 8000,
  doneOn: '2026-12-20',
};

test('기록을 만들고, 보고, 고치고, 지울 수 있다', async () => {
  const token = await signUp('a@example.com');
  const created = await server.request('POST', '/records', { token, body: record });
  assert.equal(created.status, 201);
  const { id, ...saved } = created.body.record;
  assert.deepEqual(saved, { ...record, photoVersion: null });

  const change = { ...record, rating: 3, comment: '', cost: 0, activityName: '바꿀 수 없음' };
  // 같은 내용으로 다시 저장해도 성공해야 한다.
  for (let i = 0; i < 2; i++) {
    const updated = await server.request('PUT', `/records/${id}`, { token, body: change });
    assert.equal(updated.status, 200);
    assert.deepEqual(updated.body.record, {
      ...change,
      id,
      activityName: record.activityName,
      photoVersion: null,
    });
  }

  assert.equal((await server.request('DELETE', `/records/${id}`, { token })).status, 204);
  assert.equal((await server.request('DELETE', `/records/${id}`, { token })).status, 404);
  const list = await server.request('GET', '/records', { token });
  assert.deepEqual(list.body, { records: [] });
});

test('최근에 한 활동부터 보여준다', async () => {
  const token = await signUp('a@example.com');
  for (const doneOn of ['2026-12-01', '2026-12-20', '2026-11-30']) {
    await server.request('POST', '/records', { token, body: { ...record, doneOn } });
  }
  const { body } = await server.request('GET', '/records', { token });
  assert.deepEqual(
    body.records.map((r) => r.doneOn),
    ['2026-12-20', '2026-12-01', '2026-11-30'],
  );
});

test('직접 만든 활동은 activityId 없이 기록한다', async () => {
  const token = await signUp('a@example.com');
  const { activityId, ...custom } = record;
  const created = await server.request('POST', '/records', { token, body: custom });
  assert.equal(created.status, 201);
  assert.equal(created.body.record.activityId, null);
});

test('다른 사람의 기록은 보거나 바꿀 수 없다', async () => {
  const owner = await signUp('owner@example.com');
  const other = await signUp('other@example.com');
  const { body } = await server.request('POST', '/records', { token: owner, body: record });
  const path = `/records/${body.record.id}`;

  assert.deepEqual((await server.request('GET', '/records', { token: other })).body.records, []);
  const update = await server.request('PUT', path, { token: other, body: { ...record, rating: 1 } });
  assert.equal(update.status, 404);
  assert.equal((await server.request('DELETE', path, { token: other })).status, 404);

  const mine = await server.request('GET', '/records', { token: owner });
  assert.equal(mine.body.records[0].rating, 5);
});

test('로그인하지 않으면 거절한다', async () => {
  assert.equal((await server.request('GET', '/records')).status, 401);
  assert.equal((await server.request('POST', '/records', { body: record })).status, 401);
});

test('잘못된 값을 거절한다', async () => {
  const token = await signUp('a@example.com');
  const invalid = [
    { rating: 0 },
    { rating: 6 },
    { rating: 4.5 },
    { rating: '5' },
    { durationMinutes: 0 },
    { durationMinutes: 1441 },
    { cost: -1 },
    { cost: null },
    { comment: 'a'.repeat(201) },
    { doneOn: '2026-02-30' },
    { doneOn: '2026-13-01' },
    { doneOn: '0000-01-01' },
    { doneOn: undefined },
    { activityName: ' ' },
    { activityId: 5 },
  ];
  for (const change of invalid) {
    const res = await server.request('POST', '/records', { token, body: { ...record, ...change } });
    assert.equal(res.status, 400, JSON.stringify(change));
  }
  assert.equal((await server.request('DELETE', '/records/abc', { token })).status, 404);
});
