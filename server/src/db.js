import { readFile } from 'node:fs/promises';
import mysql from 'mysql2/promise';

export function createPool(dbConfig) {
  return mysql.createPool({
    ...dbConfig,
    charset: 'utf8mb4',
    // DATE를 Date 객체로 바꾸면 시간대에 따라 하루가 밀릴 수 있어 문자열로 받는다.
    dateStrings: ['DATE'],
    connectionLimit: 5,
    // 클라우드 DB는 쉬는 연결을 끊으므로, 끊기기 전에 먼저 정리한다.
    maxIdle: 1,
    idleTimeout: 30_000,
  });
}

/** DB와 테이블이 없으면 만든다. */
export async function applySchema({ database, ...dbConfig }) {
  if (!/^\w+$/.test(database)) throw new Error('DB_NAME에는 영문, 숫자, _만 쓸 수 있습니다.');
  const sql = await readFile(new URL('../db/schema.sql', import.meta.url), 'utf8');
  const connection = await mysql.createConnection(dbConfig);
  try {
    await connection.query(`CREATE DATABASE IF NOT EXISTS \`${database}\` CHARACTER SET utf8mb4`);
    await connection.query(`USE \`${database}\``);
    // 문장마다 줄 끝의 세미콜론으로 나눠 하나씩 실행한다.
    for (const statement of sql.split(/;\s*$/m)) {
      if (statement.trim()) await connection.query(statement);
    }
  } finally {
    await connection.end();
  }
}
