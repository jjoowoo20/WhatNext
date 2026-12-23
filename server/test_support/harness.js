import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, before, beforeEach } from 'node:test';

import { createApp } from '../src/app.js';
import { loadConfig } from '../src/config.js';
import { applySchema, createPool } from '../src/db.js';
import { createPhotoStore } from '../src/photo_store.js';

/** 테스트용 DB와 서버를 준비한다. 테스트마다 모든 사용자를 지운다. */
export function startTestServer() {
  const config = loadConfig();
  // 데이터를 지우므로 반드시 별도 DB에서만 돌린다.
  const db = { ...config.db, database: `${config.db.database}_test` };
  const context = { uploads: undefined, pool: undefined, baseUrl: undefined, jwtSecret: config.jwtSecret, request };
  let server;

  before(async () => {
    await applySchema(db);
    context.pool = createPool(db);
    context.uploads = await mkdtemp(join(tmpdir(), 'whatnext-uploads-'));
    server = createApp({
      pool: context.pool,
      jwtSecret: config.jwtSecret,
      photoStore: createPhotoStore(context.uploads),
    }).listen(0, '127.0.0.1');
    await new Promise((resolve) => server.once('listening', resolve));
    context.baseUrl = `http://127.0.0.1:${server.address().port}`;
  });

  after(async () => {
    server?.close();
    await context.pool?.end();
    if (context.uploads) await rm(context.uploads, { recursive: true, force: true });
  });

  beforeEach(() => context.pool.query('DELETE FROM users'));

  async function request(method, path, { body, token } = {}) {
    const res = await fetch(context.baseUrl + path, {
      method,
      headers: {
        'Content-Type': 'application/json',
        ...(token && { Authorization: `Bearer ${token}` }),
      },
      body: typeof body === 'string' ? body : JSON.stringify(body),
    });
    const text = await res.text();
    return { status: res.status, body: text ? JSON.parse(text) : null };
  }

  return context;
}
