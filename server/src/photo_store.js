import { randomUUID } from 'node:crypto';
import { mkdir, rm, writeFile } from 'node:fs/promises';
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

/** 사진 파일을 폴더 하나에 무작위 이름으로 보관한다. */
export function createPhotoStore(root) {
  return {
    root,
    async save(bytes) {
      const fileName = randomUUID();
      await mkdir(root, { recursive: true });
      await writeFile(join(root, fileName), bytes);
      return fileName;
    },
    async remove(fileName) {
      try {
        await rm(join(root, fileName), { force: true });
      } catch (error) {
        // DB에서는 이미 지워졌으므로 요청을 실패시키지 않는다.
        console.error('사진 파일을 지우지 못했습니다:', error.message);
      }
    },
  };
}
