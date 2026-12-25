import { fileURLToPath } from 'node:url';

import { createApp } from './app.js';
import { loadConfig } from './config.js';
import { applySchema, createPool } from './db.js';
import { createKakaoPlaceSearch } from './kakao_places.js';
import { createDatabasePhotoStore, createFilePhotoStore } from './photo_store.js';

const config = loadConfig();
await applySchema(config.db);
const pool = createPool(config.db);

const app = createApp({
  pool,
  trustProxy: config.trustProxy,
  version: config.version,
  jwtSecret: config.jwtSecret,
  searchPlaces: createKakaoPlaceSearch({ apiKey: config.kakaoRestApiKey }),
  photoStore: config.storesPhotosInDatabase
    ? createDatabasePhotoStore(pool)
    : createFilePhotoStore(fileURLToPath(new URL('../uploads', import.meta.url))),
  webRoot: fileURLToPath(new URL('../../build/web', import.meta.url)),
});
app.listen(config.port, config.host, (error) => {
  if (error) throw error;
  console.log(`WhatNext 서버: http://${config.host}:${config.port}`);
});
