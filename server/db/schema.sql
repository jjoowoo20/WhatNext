-- 서버가 시작할 때마다 실행되므로 여러 번 실행해도 안전해야 한다.
CREATE TABLE IF NOT EXISTS users (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  email VARCHAR(254) NOT NULL UNIQUE,
  password_hash CHAR(60) NOT NULL,
  nickname VARCHAR(20) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) DEFAULT CHARSET = utf8mb4;

-- 활동 목록은 앱의 JSON에 있으므로 외래 키 대신 id와 당시 이름을 함께 저장한다.
-- 룰렛에 직접 넣은 활동은 activity_id가 NULL이다.
CREATE TABLE IF NOT EXISTS activity_records (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  activity_id VARCHAR(50) NULL,
  activity_name VARCHAR(30) NOT NULL,
  rating TINYINT UNSIGNED NOT NULL,
  comment VARCHAR(200) NOT NULL,
  duration_minutes SMALLINT UNSIGNED NOT NULL,
  cost INT UNSIGNED NOT NULL,
  done_on DATE NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_user_done_on (user_id, done_on),
  CONSTRAINT fk_records_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4;

CREATE TABLE IF NOT EXISTS favorites (
  user_id INT UNSIGNED NOT NULL,
  activity_id VARCHAR(50) NOT NULL,
  created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (user_id, activity_id),
  CONSTRAINT fk_favorites_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4;

-- 기록 하나에 사진 한 장. 파일은 server/uploads에 두고 여기에는 이름만 저장한다.
CREATE TABLE IF NOT EXISTS record_photos (
  record_id INT UNSIGNED NOT NULL PRIMARY KEY,
  file_name CHAR(36) NOT NULL,
  content_type VARCHAR(20) NOT NULL,
  CONSTRAINT fk_photos_record FOREIGN KEY (record_id) REFERENCES activity_records (id)
    ON DELETE CASCADE
) DEFAULT CHARSET = utf8mb4;

-- 사진을 파일 대신 DB에 보관할 때(PHOTO_STORAGE=database)만 쓴다.
CREATE TABLE IF NOT EXISTS photo_files (
  name CHAR(36) NOT NULL PRIMARY KEY,
  bytes MEDIUMBLOB NOT NULL
) DEFAULT CHARSET = utf8mb4;
