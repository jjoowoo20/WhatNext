import { HttpError } from './http_error.js';

const SEARCH_URL = 'https://dapi.kakao.com/v2/local/search/keyword.json';
const RADIUS_METERS = 5000;
const TIMEOUT_MS = 8000;

/** 카카오 로컬 API로 가까운 장소를 찾는 함수를 만든다. */
export function createKakaoPlaceSearch({ apiKey, fetch = globalThis.fetch }) {
  return async ({ query, latitude, longitude }) => {
    if (!apiKey) throw new HttpError(503, '장소 검색 키가 아직 설정되지 않았어요.');

    const params = new URLSearchParams({
      query,
      x: String(longitude),
      y: String(latitude),
      radius: String(RADIUS_METERS),
      sort: 'distance',
      size: '15',
    });
    let body;
    try {
      const res = await fetch(`${SEARCH_URL}?${params}`, {
        headers: { Authorization: `KakaoAK ${apiKey}` },
        signal: AbortSignal.timeout(TIMEOUT_MS),
      });
      if (!res.ok) throw new Error(`카카오 응답 ${res.status}: ${await res.text()}`);
      body = await res.json();
    } catch (error) {
      console.error('장소 검색 실패:', error.message);
      throw new HttpError(502, '장소를 불러오지 못했어요. 잠시 후 다시 시도해 주세요.');
    }

    return body.documents.map((d) => ({
      id: d.id,
      name: d.place_name,
      address: d.road_address_name || d.address_name,
      phone: d.phone,
      latitude: Number(d.y),
      longitude: Number(d.x),
      distanceMeters: Number(d.distance),
    }));
  };
}
