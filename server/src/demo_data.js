// 체험 계정에 채워 둘 기록. 통계와 취향 분석이 볼만하게 나오도록 골랐다.
// 날짜는 언제 체험해도 최근 6개월이 되도록 며칠 전인지로 적는다.
export const DEMO_RECORDS = [
  ['karaoke', '노래방 가기', 5, 90, 7000, 2, '스트레스가 확 풀렸다'],
  ['bowling', '볼링장 가기', 5, 60, 8000, 9, '처음으로 스트라이크!'],
  ['basketball', '농구하기', 5, 60, 0, 16, '끝나고 마신 물이 제일 맛있었다'],
  ['escape_room', '방탈출 하기', 4, 90, 22000, 27, '10초 남기고 탈출'],
  ['karaoke', '노래방 가기', 4, 60, 5000, 41, ''],
  ['cafe', '카페에서 쉬기', 3, 60, 5000, 48, '사람이 너무 많았다'],
  ['bowling', '볼링장 가기', 4, 90, 12000, 63, ''],
  ['walk', '동네 산책하기', 3, 30, 0, 76, ''],
  ['karaoke', '노래방 가기', 5, 120, 9000, 98, '목이 쉴 때까지'],
  ['movie', '영화관 가기', 4, 150, 15000, 126, ''],
  ['nap', '낮잠 자기', 2, 30, 0, 150, '밤에 잠이 안 왔다'],
].map(([activityId, activityName, rating, durationMinutes, cost, daysAgo, comment]) => ({
  activityId,
  activityName,
  rating,
  durationMinutes,
  cost,
  daysAgo,
  comment,
}));

export const DEMO_FAVORITES = ['karaoke', 'basketball', 'board_game'];
