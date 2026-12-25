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
    port: Number(process.env.PORT ?? 4100),
    // 앞에 있는 프록시 수. 접속자의 실제 주소로 요청 횟수를 세는 데 쓴다.
    trustProxy: Number(process.env.TRUST_PROXY ?? 0),
    // Render가 배포한 커밋을 알려준다. 이 PC에서는 null이다.
    version: process.env.RENDER_GIT_COMMIT ?? null,
    jwtSecret: required('JWT_SECRET'),
    storesPhotosInDatabase: process.env.PHOTO_STORAGE === 'database',
    // 없어도 장소 검색 외의 기능은 쓸 수 있다.
    kakaoRestApiKey: process.env.KAKAO_REST_API_KEY ?? '',
    db: {
      host: dbHost,
      port: Number(process.env.DB_PORT ?? 3306),
      user: required('DB_USER'),
      password: required('DB_PASSWORD'),
      database: required('DB_NAME'),
      // MySQL 8의 기본 인증에 필요하다. 네트워크를 거치면 비밀번호가 새어 나갈 수 있어
      // DB가 같은 컴퓨터에 있을 때만 허용한다.
      allowPublicKeyRetrieval: LOCAL_HOSTS.includes(dbHost),
      // 인터넷 너머의 DB에는 암호화해서 접속하고 서버 인증서도 확인한다.
      ...(process.env.DB_SSL === 'true' && { ssl: { minVersion: 'TLSv1.2' } }),
    },
  };
}
