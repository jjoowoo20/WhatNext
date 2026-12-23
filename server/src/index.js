import { createApp } from './app.js';
import { loadConfig } from './config.js';
import { applySchema, createPool } from './db.js';
import { createKakaoPlaceSearch } from './kakao_places.js';

const config = loadConfig();
await applySchema(config.db);

const app = createApp({
  pool: createPool(config.db),
  jwtSecret: config.jwtSecret,
  searchPlaces: createKakaoPlaceSearch({ apiKey: config.kakaoRestApiKey }),
});
app.listen(config.port, config.host, (error) => {
  if (error) throw error;
  console.log(`WhatNext 서버: http://${config.host}:${config.port}`);
});
