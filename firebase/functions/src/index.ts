import * as admin from "firebase-admin";
import * as functions from "firebase-functions/v1";

admin.initializeApp();
const db = admin.firestore();

// ────────────────────────────────────────────
// authDebug: 인증 진단용 (임시)
// ────────────────────────────────────────────
export const authDebug = functions.https.onRequest(async (req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  const authHeader = req.headers["authorization"] ?? "";
  if (!authHeader.startsWith("Bearer ")) {
    res.json({ ok: false, reason: "NO_BEARER_TOKEN" });
    return;
  }
  const token = authHeader.substring(7);
  try {
    const decoded = await admin.auth().verifyIdToken(token);
    res.json({ ok: true, uid: decoded.uid, iss: decoded.iss, aud: decoded.aud });
  } catch (e: any) {
    res.json({ ok: false, error: e.message, code: e.code, errorInfo: e.errorInfo });
  }
});

// ────────────────────────────────────────────
// createPass: 결제 완료 후 패스 발급 (onRequest + 수동 인증)
// ────────────────────────────────────────────
export const createPass = functions.https.onRequest(async (req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Headers", "Authorization, Content-Type");
  if (req.method === "OPTIONS") { res.status(204).send(""); return; }
  if (req.method !== "POST") { res.status(405).send("Method Not Allowed"); return; }

  // 1. 인증 토큰 검증
  const authHeader = (req.headers["authorization"] ?? "") as string;
  if (!authHeader.startsWith("Bearer ")) {
    res.status(401).json({ error: { status: "UNAUTHENTICATED", message: "인증이 필요합니다." } });
    return;
  }
  let uid: string;
  try {
    const decoded = await admin.auth().verifyIdToken(authHeader.substring(7));
    uid = decoded.uid;
  } catch (e: any) {
    console.error("[createPass] verifyIdToken failed:", e.message);
    res.status(401).json({ error: { status: "UNAUTHENTICATED", message: "토큰이 유효하지 않습니다." } });
    return;
  }

  // 2. 요청 데이터 파싱
  const data = req.body?.data ?? req.body ?? {};
  const { pass_type_id, payment_tid, payment_amount } = data;

  // 3. 패스 종류 조회
  const passTypeSnap = await db.collection("pass_types").doc(pass_type_id).get();
  if (!passTypeSnap.exists) {
    res.status(404).json({ error: { status: "NOT_FOUND", message: "유효하지 않은 패스 종류입니다." } });
    return;
  }
  const passType = passTypeSnap.data()!;

  // 4. 유효기간 계산
  const now = new Date();
  let validUntil: Date;
  if (passType.duration_hours) {
    validUntil = new Date(now.getTime() + passType.duration_hours * 3600000);
  } else {
    validUntil = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59);
  }

  // 5. 고유 패스 ID 생성
  const dateStr = `${now.getFullYear()}${String(now.getMonth() + 1).padStart(2, "0")}${String(now.getDate()).padStart(2, "0")}`;
  const randomStr = Math.random().toString(36).substr(2, 8).toUpperCase();
  const passId = `SN-${dateStr}-${randomStr}`;

  const passData = {
    id: passId,
    user_id: uid,
    pass_type_id,
    status: "active",
    valid_from: admin.firestore.Timestamp.fromDate(now),
    valid_until: admin.firestore.Timestamp.fromDate(validUntil),
    rides_used: 0,
    max_rides: passType.max_rides ?? null,
    payment_tid: payment_tid ?? null,
    payment_amount: payment_amount ?? passType.price,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
  };

  await db.collection("passes").doc(passId).set(passData);
  console.log("[createPass] pass created:", passId, "uid:", uid);

  res.json({ result: { pass: { ...passData, valid_from: now.toISOString(), valid_until: validUntil.toISOString() } } });
});

// ────────────────────────────────────────────
// validatePass: 기사 앱 QR 스캔 시 호출
// ────────────────────────────────────────────
export const validatePass = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "로그인이 필요합니다.");
  }

  const { pass_id, bus_route, device_id } = data;

  if (!pass_id) {
    return { valid: false, reason: "NO_PASS_ID" };
  }

  const passSnap = await db.collection("passes").doc(pass_id).get();
  if (!passSnap.exists) {
    return { valid: false, reason: "NOT_FOUND" };
  }

  const pass = passSnap.data()!;
  const now = new Date();
  const validUntil: Date = (pass.valid_until as admin.firestore.Timestamp).toDate();

  // 만료 체크
  if (validUntil < now) {
    return { valid: false, reason: "EXPIRED" };
  }

  // 상태 체크
  if (pass.status !== "active") {
    return { valid: false, reason: "USED_UP" };
  }

  // 횟수 체크
  if (pass.max_rides !== null && pass.rides_used >= pass.max_rides) {
    await db.collection("passes").doc(pass_id).update({ status: "used_up" });
    return { valid: false, reason: "USED_UP" };
  }

  // 탑승 기록 저장
  await db.collection("ride_logs").add({
    pass_id,
    bus_route: bus_route ?? "UNKNOWN",
    scanned_at: admin.firestore.FieldValue.serverTimestamp(),
    scanned_by: device_id ?? "UNKNOWN",
    is_offline: false,
  });

  // rides_used 증가
  if (pass.max_rides !== null) {
    const newRidesUsed = pass.rides_used + 1;
    const newStatus = newRidesUsed >= pass.max_rides ? "used_up" : "active";
    await db.collection("passes").doc(pass_id).update({
      rides_used: newRidesUsed,
      status: newStatus,
    });
  }

  // 패스 종류 이름 조회
  const passTypeSnap = await db.collection("pass_types").doc(pass.pass_type_id).get();
  const passName = passTypeSnap.data()?.name ?? pass.pass_type_id;

  return {
    valid: true,
    pass_name: passName,
    valid_until: validUntil.toISOString(),
    rides_remaining: pass.max_rides !== null ? pass.max_rides - pass.rides_used - 1 : null,
  };
});

// ────────────────────────────────────────────
// kakaoCustomToken: 카카오 로그인 → Firebase Custom Token 발급
// ────────────────────────────────────────────
export const kakaoCustomToken = functions.https.onCall(async (data) => {
  console.log("kakaoCustomToken called, data keys:", Object.keys(data || {}));
  const { kakao_access_token } = data;
  if (!kakao_access_token) {
    throw new functions.https.HttpsError("invalid-argument", "카카오 액세스 토큰이 필요합니다.");
  }

  // 카카오 사용자 정보 조회 (10초 타임아웃)
  console.log("Calling Kakao API...");
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 10000);
  let response: Response;
  try {
    response = await fetch("https://kapi.kakao.com/v2/user/me", {
      headers: { Authorization: `Bearer ${kakao_access_token}` },
      signal: controller.signal,
    });
  } catch (e) {
    clearTimeout(timeout);
    console.error("Kakao API fetch error:", e);
    throw new functions.https.HttpsError("internal", `카카오 API 호출 실패: ${e}`);
  }
  clearTimeout(timeout);
  console.log("Kakao API response status:", response.status);

  if (!response.ok) {
    throw new functions.https.HttpsError("unauthenticated", "카카오 토큰이 유효하지 않습니다.");
  }

  const kakaoUser = await response.json() as { id: number; kakao_account?: { profile?: { nickname?: string } } };
  const uid = `kakao:${kakaoUser.id}`;

  // Firebase Custom Token 발급
  const customToken = await admin.auth().createCustomToken(uid, {
    kakao_id: kakaoUser.id,
    name: kakaoUser.kakao_account?.profile?.nickname ?? "",
  });

  // Firestore users 문서 생성 (없으면)
  const userRef = db.collection("users").doc(uid);
  const userSnap = await userRef.get();
  if (!userSnap.exists) {
    await userRef.set({
      uid,
      name: kakaoUser.kakao_account?.profile?.nickname ?? "",
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  return {
    custom_token: customToken,
    name: kakaoUser.kakao_account?.profile?.nickname ?? "",
  };
});
