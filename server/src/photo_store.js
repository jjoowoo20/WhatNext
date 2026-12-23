import { randomUUID } from 'node:crypto';
import { mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { join } from 'node:path';

/** 파일 앞부분으로 실제 형식을 알아낸다. 지원하지 않으면 null. */
export function detectImageType(bytes) {
  if (bytes.subarray(0, 3).equals(Buffer.from([0xff, 0xd8, 0xff]))) return 'image/jpeg';
  if (bytes.subarray(0, 8).equals(Buffer.from('\x89PNG\r\n\x1a\n', 'latin1'))) return 'image/png';
  if (bytes.toString('latin1', 0, 4) === 'RIFF' && bytes.toString('latin1', 8, 12) === 'WEBP') {
    return 'image/webp';
  }
  return null;
}

// 두 보관소 모두 save는 무작위 이름을 돌려주고, read는 사진이 없으면 null을 돌려준다.

/** 사진을 폴더에 파일로 보관한다. */
export function createFilePhotoStore(root) {
  return {
    async save(bytes) {
      const name = randomUUID();
      await mkdir(root, { recursive: true });
      await writeFile(join(root, name), bytes);
      return name;
    },
    async read(name) {
      try {
        return await readFile(join(root, name));
      } catch (error) {
        if (error.code === 'ENOENT') return null;
        throw error;
      }
    },
    async remove(name) {
      await rm(join(root, name), { force: true });
    },
  };
}

/** 사진을 DB에 보관한다. 재시작하면 파일이 사라지는 무료 호스팅에서 쓴다. */
export function createDatabasePhotoStore(pool) {
  return {
    async save(bytes) {
      const name = randomUUID();
      await pool.query('INSERT INTO photo_files (name, bytes) VALUES (?, ?)', [name, bytes]);
      return name;
    },
    async read(name) {
      const [rows] = await pool.execute('SELECT bytes FROM photo_files WHERE name = ?', [name]);
      return rows[0]?.bytes ?? null;
    },
    async remove(name) {
      await pool.execute('DELETE FROM photo_files WHERE name = ?', [name]);
    },
  };
}
