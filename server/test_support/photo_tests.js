import assert from 'node:assert/strict';
import { test } from 'node:test';

import { startTestServer } from './harness.js';

/** 어느 보관소를 쓰든 같은 동작을 확인한다. */
export function definePhotoTests({ storesPhotosInDatabase }) {
  const server = startTestServer({ storesPhotosInDatabase });

  const jpeg = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.from('jpeg-data')]);
  const png = Buffer.concat([Buffer.from('\x89PNG\r\n\x1a\n', 'latin1'), Buffer.from('png-data')]);

  async function signUp(email) {
    const { body } = await server.request('POST', '/auth/signup', {
      body: { email, password: 'password-1', nickname: '테스터' },
    });
    return body.token;
  }

  async function createRecord(token) {
    const { body } = await server.request('POST', '/records', {
      token,
      body: {
        activityName: '볼링',
        rating: 5,
        durationMinutes: 60,
        cost: 0,
        doneOn: '2026-12-20',
      },
    });
    return body.record.id;
  }

  const photo = (method, id, token, body) =>
    fetch(`${server.baseUrl}/records/${id}/photo`, {
      method,
      headers: {
        ...(token && { Authorization: `Bearer ${token}` }),
        ...(body && { 'Content-Type': 'application/octet-stream' }),
      },
      body,
    });

  test('사진을 올리고, 바꾸고, 지운다', async () => {
    const token = await signUp('a@example.com');
    const id = await createRecord(token);
    assert.equal((await photo('GET', id, token)).status, 404);

    const first = await (await photo('PUT', id, token, jpeg)).json();
    assert.ok(first.record.photoVersion);
    const second = await (await photo('PUT', id, token, png)).json();
    assert.notEqual(second.record.photoVersion, first.record.photoVersion);
    // 바꾸기 전 파일은 남지 않는다.
    assert.deepEqual(await server.storedPhotos(), [second.record.photoVersion]);

    const downloaded = await photo('GET', id, token);
    assert.equal(downloaded.headers.get('Content-Type'), 'image/png');
    assert.match(downloaded.headers.get('Cache-Control'), /private/);
    assert.deepEqual(Buffer.from(await downloaded.arrayBuffer()), png);

    const removed = await (await photo('DELETE', id, token)).json();
    assert.equal(removed.record.photoVersion, null);
    assert.deepEqual(await server.storedPhotos(), []);
  });

  test('기록을 지우면 사진 파일도 지운다', async () => {
    const token = await signUp('a@example.com');
    const id = await createRecord(token);
    await photo('PUT', id, token, jpeg);
    assert.equal((await server.request('DELETE', `/records/${id}`, { token })).status, 204);
    assert.deepEqual(await server.storedPhotos(), []);
  });

  test('다른 사람의 사진은 보거나 바꿀 수 없다', async () => {
    const owner = await signUp('owner@example.com');
    const other = await signUp('other@example.com');
    const id = await createRecord(owner);
    await photo('PUT', id, owner, jpeg);

    assert.equal((await photo('GET', id)).status, 401);
    assert.equal((await photo('GET', id, other)).status, 404);
    assert.equal((await photo('PUT', id, other, png)).status, 404);
    assert.equal((await photo('DELETE', id, other)).status, 404);
    assert.deepEqual(Buffer.from(await (await photo('GET', id, owner)).arrayBuffer()), jpeg);
    await server.request('DELETE', `/records/${id}`, { token: owner });
  });

  test('사진이 아니거나 너무 크면 거절한다', async () => {
    const token = await signUp('a@example.com');
    const id = await createRecord(token);
    assert.equal((await photo('PUT', id, token, Buffer.from('<svg></svg>'))).status, 400);
    assert.equal((await photo('PUT', id, token)).status, 400);
    const huge = Buffer.concat([jpeg, Buffer.alloc(5 * 1024 * 1024)]);
    const rejected = await photo('PUT', id, token, huge);
    assert.equal(rejected.status, 413);
    assert.match((await rejected.json()).error, /5MB/);
    assert.deepEqual(await server.storedPhotos(), []);
  });
}
