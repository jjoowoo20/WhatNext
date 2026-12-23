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

const list = async (token) =>
  (await server.request('GET', '/favorites', { token })).body.activityIds;

test('추가와 삭제는 여러 번 해도 같고, 최근에 추가한 순서로 보인다', async () => {
  const token = await signUp('a@example.com');
  for (const id of ['walk', 'bowling', 'walk']) {
    assert.equal((await server.request('PUT', `/favorites/${id}`, { token })).status, 204);
  }
  assert.deepEqual(await list(token), ['bowling', 'walk']);

  for (let i = 0; i < 2; i++) {
    assert.equal((await server.request('DELETE', '/favorites/bowling', { token })).status, 204);
  }
  assert.deepEqual(await list(token), ['walk']);
});

test('다른 사람의 즐겨찾기에 영향을 주지 않는다', async () => {
  const owner = await signUp('owner@example.com');
  const other = await signUp('other@example.com');
  await server.request('PUT', '/favorites/walk', { token: owner });
  assert.deepEqual(await list(other), []);
  await server.request('DELETE', '/favorites/walk', { token: other });
  assert.deepEqual(await list(owner), ['walk']);
});

test('로그인하지 않았거나 잘못된 id면 거절한다', async () => {
  assert.equal((await server.request('GET', '/favorites')).status, 401);
  assert.equal((await server.request('PUT', '/favorites/walk')).status, 401);
  const token = await signUp('a@example.com');
  for (const id of ['a-b', '%20', 'a'.repeat(51)]) {
    assert.equal((await server.request('PUT', `/favorites/${id}`, { token })).status, 400, id);
  }
});
