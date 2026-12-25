import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';

import { createApp } from '../src/app.js';
import { createKakaoPlaceSearch } from '../src/kakao_places.js';

let server;
let baseUrl;
let kakaoResponse;
let kakaoRequest;

const document = {
  id: '123',
  place_name: '코인노래방',
  address_name: '서울 중구 태평로1가 31',
  road_address_name: '',
  phone: '',
  x: '126.978',
  y: '37.566',
  distance: '350',
};

before(async () => {
  const searchPlaces = createKakaoPlaceSearch({
    apiKey: 'secret-key',
    fetch: async (url, options) => {
      kakaoRequest = { url: new URL(url), options };
      return kakaoResponse();
    },
  });
  // 장소 검색은 DB와 로그인을 쓰지 않는다.
  server = createApp({ pool: null, jwtSecret: 'test', searchPlaces }).listen(0, '127.0.0.1');
  await new Promise((resolve) => server.once('listening', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(() => server.close());

const search = async (params) => {
  const res = await fetch(`${baseUrl}/places?${new URLSearchParams(params)}`);
  return { status: res.status, body: await res.json() };
};
const seoul = { query: ' 노래방 ', latitude: '37.57', longitude: '126.98' };

test('가까운 순서로 요청하고 필요한 값만 돌려준다', async () => {
  kakaoResponse = () => Response.json({ documents: [document] });
  const { status, body } = await search(seoul);

  assert.equal(status, 200);
  assert.deepEqual(body.places, [
    {
      id: '123',
      name: '코인노래방',
      address: '서울 중구 태평로1가 31',
      phone: '',
      latitude: 37.566,
      longitude: 126.978,
      distanceMeters: 350,
    },
  ]);
  const { searchParams } = kakaoRequest.url;
  assert.equal(searchParams.get('query'), '노래방');
  assert.equal(searchParams.get('x'), '126.98');
  assert.equal(searchParams.get('y'), '37.57');
  assert.equal(searchParams.get('sort'), 'distance');
  assert.equal(kakaoRequest.options.headers.Authorization, 'KakaoAK secret-key');
});

test('카카오 오류의 내용과 키를 앱에 노출하지 않는다', async (t) => {
  t.mock.method(console, 'error', () => {});
  for (const response of [
    () => Response.json({ message: 'secret-key is wrong' }, { status: 401 }),
    () => {
      throw new Error('network');
    },
  ]) {
    kakaoResponse = response;
    const { status, body } = await search(seoul);
    assert.equal(status, 502);
    assert.doesNotMatch(JSON.stringify(body), /secret|network/);
  }
});

test('잘못된 검색어와 위치를 거절한다', async () => {
  for (const change of [
    { query: ' ' },
    { query: 'a'.repeat(31) },
    { latitude: '' },
    { latitude: '91' },
    { longitude: 'abc' },
    { longitude: '181' },
  ]) {
    assert.equal((await search({ ...seoul, ...change })).status, 400, JSON.stringify(change));
  }
});

test('키가 없으면 설정이 필요하다고 알린다', async () => {
  await assert.rejects(createKakaoPlaceSearch({ apiKey: '' })(seoul), { status: 503 });
});
