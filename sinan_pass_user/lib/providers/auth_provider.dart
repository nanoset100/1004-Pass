import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart' as kakao;

final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

final authProvider = Provider((ref) => AuthService());

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _functions = FirebaseFunctions.instance;

  Future<void> signInWithKakao() async {
    // KakaoTalk 설치 시 앱 로그인, 아닌 경우 브라우저 로그인
    kakao.OAuthToken token;
    if (await kakao.isKakaoTalkInstalled()) {
      token = await kakao.UserApi.instance.loginWithKakaoTalk();
    } else {
      token = await kakao.UserApi.instance.loginWithKakaoAccount();
    }
    final kakaoToken = token.accessToken;

    // Cloud Function에서 Firebase Custom Token 발급
    final result = await _functions
        .httpsCallable('kakaoCustomToken',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 30)))
        .call({'kakao_access_token': kakaoToken});

    final customToken = result.data['custom_token'] as String;
    final name = (result.data['name'] as String?) ?? '';
    await _auth.signInWithCustomToken(customToken);
    if (name.isNotEmpty) {
      await _auth.currentUser?.updateDisplayName(name);
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    try {
      await kakao.UserApi.instance.logout();
    } catch (_) {}
  }

  User? get currentUser => _auth.currentUser;
}
