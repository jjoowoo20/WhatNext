/** 사용자에게 그대로 보여줘도 되는 메시지를 담은 오류. */
export class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}
