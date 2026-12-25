/** 사용자의 기록, 사진, 즐겨찾기와 계정을 모두 지운다. */
export async function deleteUser({ pool, photoStore }, userId) {
  const photos = await deleteRows(pool, userId);
  for (const name of photos) {
    try {
      await photoStore.remove(name);
    } catch (error) {
      // 계정은 이미 지워졌으므로 나머지 사진도 계속 지운다.
      console.error('지운 사용자의 사진을 지우지 못했습니다:', name, error.message);
    }
  }
}

/** DB의 데이터를 한꺼번에 지우고, 지워야 할 사진 이름을 돌려준다. */
async function deleteRows(pool, userId) {
  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    const [photos] = await connection.execute(
      `SELECT p.file_name FROM record_photos p
        JOIN activity_records r ON r.id = p.record_id WHERE r.user_id = ?`,
      [userId],
    );
    // 외래 키를 지원하지 않는 호환 DB에서도 남지 않게 하나씩 지운다.
    await connection.execute(
      `DELETE FROM record_photos
        WHERE record_id IN (SELECT id FROM activity_records WHERE user_id = ?)`,
      [userId],
    );
    await connection.execute('DELETE FROM activity_records WHERE user_id = ?', [userId]);
    await connection.execute('DELETE FROM favorites WHERE user_id = ?', [userId]);
    await connection.execute('DELETE FROM users WHERE id = ?', [userId]);
    await connection.commit();
    return photos.map((photo) => photo.file_name);
  } catch (error) {
    await connection.rollback();
    throw error;
  } finally {
    connection.release();
  }
}
