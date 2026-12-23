import { readFile } from 'node:fs/promises';
import mysql from 'mysql2/promise';

export function createPool(dbConfig) {
  return mysql.createPool({
    ...dbConfig,
    charset: 'utf8mb4',
    // DATE를 Date 객체로 바꾸면 시간대에 따라 하루가 밀릴 수 있어 문자열로 받는다.
    dateStrings: ['DATE'],
  });
}

export async function applySchema(dbConfig) {
  const sql = await readFile(new URL('../db/schema.sql', import.meta.url), 'utf8');
  // 여러 문장 실행은 여기서만 허용하고, 요청을 처리하는 풀에서는 꺼 둔다.
  const connection = await mysql.createConnection({ ...dbConfig, multipleStatements: true });
  try {
    await connection.query(sql);
  } finally {
    await connection.end();
  }
}
