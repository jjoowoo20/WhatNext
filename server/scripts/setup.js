// .env와, MySQL root로 한 번 실행할 SQL을 만든다. 기존 .env는 덮어쓰지 않는다.
import { randomBytes } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { parseEnv } from 'node:util';

const root = new URL('../', import.meta.url);
const envFile = new URL('.env', root);

if (!existsSync(envFile)) {
  const env = readFileSync(new URL('.env.example', root), 'utf8')
    .replace(/^#.*\r?\n/, '')
    .replace(/^DB_PASSWORD=.*$/m, `DB_PASSWORD=${randomBytes(24).toString('hex')}`)
    .replace(/^JWT_SECRET=.*$/m, `JWT_SECRET=${randomBytes(48).toString('hex')}`);
  writeFileSync(envFile, env);
  console.log('.env를 만들었습니다.');
} else {
  console.log('기존 .env를 사용합니다.');
}

const { DB_USER, DB_PASSWORD, DB_NAME } = parseEnv(readFileSync(envFile, 'utf8'));
for (const value of [DB_USER, DB_PASSWORD, DB_NAME]) {
  if (!/^\w+$/.test(value ?? '')) {
    throw new Error('.env의 DB_USER, DB_PASSWORD, DB_NAME에는 영문, 숫자, _만 쓸 수 있습니다.');
  }
}

const account = `'${DB_USER}'@'localhost'`;
const databases = [DB_NAME, `${DB_NAME}_test`];
writeFileSync(
  new URL('db/setup.local.sql', root),
  [
    ...databases.map((d) => `CREATE DATABASE IF NOT EXISTS \`${d}\` CHARACTER SET utf8mb4;`),
    `CREATE USER IF NOT EXISTS ${account} IDENTIFIED BY '${DB_PASSWORD}';`,
    `ALTER USER ${account} IDENTIFIED BY '${DB_PASSWORD}';`,
    ...databases.map((d) => `GRANT ALL PRIVILEGES ON \`${d}\`.* TO ${account};`),
    '',
  ].join('\n'),
);
console.log('db/setup.local.sql을 만들었습니다. MySQL root로 한 번 실행해 주세요.');
