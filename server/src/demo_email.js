/** 체험 계정을 알아보는 표시. .invalid는 실제로 쓸 수 없는 도메인이라 겹치지 않는다. */
export const DEMO_EMAIL_DOMAIN = '@demo.invalid';

export const isDemoEmail = (email) => email.endsWith(DEMO_EMAIL_DOMAIN);
