// Firebase Admin SDK로 초기 데이터를 Firestore에 삽입하는 스크립트
// 실행: node seed_data.js
// 사전조건: firebase-admin npm 설치, serviceAccountKey.json 준비

const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json'); // Firebase 콘솔에서 다운로드

admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
const db = admin.firestore();

async function seed() {
  // pass_types
  const passTypes = [
    { id: 'bus_1day',      name: '1일 자유이용권',   price: 8000,  duration_hours: 24,   max_rides: null, description: '당일 공영버스 전 노선 무제한 탑승', is_active: true },
    { id: 'bus_3day',      name: '2박3일 패스',      price: 18000, duration_hours: 72,   max_rides: null, description: '버스 + 섬 묶음 패스 결합 상품',    is_active: true },
    { id: 'purple_island', name: '퍼플섬 왕복 패스', price: 5000,  duration_hours: null, max_rides: 2,    description: '퍼플섬 전용 노선 왕복 1회',        is_active: true },
  ];

  for (const pt of passTypes) {
    await db.collection('pass_types').doc(pt.id).set(pt);
    console.log(`pass_types/${pt.id} 완료`);
  }

  // bus_routes
  const busRoutes = [
    { id: '1004', name: '1004번 (압해-목포)',  description: '신안군청 ↔ 목포터미널', is_active: true },
    { id: '2001', name: '2001번 (자은-목포)',  description: '자은도 ↔ 목포터미널',   is_active: true },
    { id: '2004', name: '2004번 (안좌-목포)',  description: '안좌도 ↔ 목포터미널',   is_active: true },
    { id: '3004', name: '3004번 (임자-목포)',  description: '임자도 ↔ 목포터미널',   is_active: true },
    { id: 'P001', name: '퍼플섬 전용',         description: '암태 ↔ 퍼플교(두리)',    is_active: true },
  ];

  for (const br of busRoutes) {
    await db.collection('bus_routes').doc(br.id).set(br);
    console.log(`bus_routes/${br.id} 완료`);
  }

  // driver_devices (테스트용)
  const drivers = [
    { device_id: 'DEVICE-TEST-001', pin: '1004', bus_route: '1004', is_active: true },
    { device_id: 'DEVICE-TEST-002', pin: '2001', bus_route: '2001', is_active: true },
  ];

  for (const d of drivers) {
    await db.collection('driver_devices').doc(d.device_id).set(d);
    console.log(`driver_devices/${d.device_id} 완료`);
  }

  console.log('\n✅ 초기 데이터 삽입 완료');
  process.exit(0);
}

seed().catch(console.error);
