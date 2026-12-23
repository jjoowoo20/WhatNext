import assert from 'node:assert/strict';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';

import { createApp } from '../src/app.js';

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
