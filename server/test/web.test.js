import assert from 'node:assert/strict';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';

import { createApp } from '../src/app.js';

test('로그인 시도가 너무 많으면 막고, 다른 기능은 막지 않는다', async (t) => {
  const pool = { execute: async () => [[]] };
  const server = createApp({ pool, jwtSecret: 'test', authLimit: 2 }).listen(0, '127.0.0.1');
  await new Promise((resolve) => server.once('listening', resolve));
  t.after(() => server.close());
  const baseUrl = `http://127.0.0.1:${server.address().port}`;

  const statuses = [];
  for (let i = 0; i < 3; i++) {
    const res = await fetch(`${baseUrl}/auth/login`, { method: 'POST' });
    statuses.push(res.status);
    if (i === 2) assert.match((await res.json()).error, /너무 많아요/);
  }
  assert.deepEqual(statuses, [401, 401, 429]);
  assert.equal((await fetch(`${baseUrl}/healthz`)).status, 200);
});

test('웹앱을 보여주되 API와 404는 그대로 동작한다', async (t) => {
  const webRoot = await mkdtemp(join(tmpdir(), 'whatnext-web-'));
  await writeFile(join(webRoot, 'index.html'), '<title>WhatNext</title>');
  const server = createApp({ pool: null, jwtSecret: 'test', webRoot }).listen(0, '127.0.0.1');
  await new Promise((resolve) => server.once('listening', resolve));
  t.after(async () => {
    server.close();
    await rm(webRoot, { recursive: true });
  });
  const get = (path) => fetch(`http://127.0.0.1:${server.address().port}${path}`);

  const page = await get('/');
  assert.equal(page.status, 200);
  assert.match(await page.text(), /WhatNext/);
  assert.equal((await get('/me')).status, 401);
  assert.equal((await get('/missing')).status, 404);
  assert.equal((await get('/..%2f..%2fpackage.json')).ok, false);
});
