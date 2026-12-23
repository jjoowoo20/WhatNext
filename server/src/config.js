function required(name) {
  const value = process.env[name];
  if (!value) {
    throw new Error(`환경 변수 ${name}이(가) 없습니다. 먼저 npm run setup을 실행하세요.`);
  }
  return value;
}

const LOCAL_HOSTS = ['localhost', '127.0.0.1', '::1'];

export function loadConfig() {
  const dbHost = process.env.DB_HOST ?? 'localhost';
  return {
    host: process.env.HOST ?? '127.0.0.1',
    port: Number(process.env.PORT ?? 3000),
    jwtSecret: required('JWT_SECRET'),
    db: {
      host: dbHost,
      port: Number(process.env.DB_PORT ?? 3306),
      user: required('DB_USER'),
      password: required('DB_PASSWORD'),
      database: required('DB_NAME'),
      // MySQL 8의 기본 인증에 필요하다. 네트워크를 거치면 비밀번호가 새어 나갈 수 있어
      // DB가 같은 컴퓨터에 있을 때만 허용한다.
      allowPublicKeyRetrieval: LOCAL_HOSTS.includes(dbHost),
    },
  };
}
