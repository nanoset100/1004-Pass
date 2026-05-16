import 'dart:convert';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../core/offline_cache.dart';

class ValidationResult {
  final bool valid;
  final String? passName;
  final DateTime? validUntil;
  final int? ridesRemaining;
  final bool isOffline;
  final String? reason;

  const ValidationResult._({
    required this.valid,
    this.passName,
    this.validUntil,
    this.ridesRemaining,
    this.isOffline = false,
    this.reason,
  });

  factory ValidationResult.valid({
    required String passName,
    required DateTime validUntil,
    int? ridesRemaining,
    bool isOffline = false,
  }) =>
      ValidationResult._(
        valid: true,
        passName: passName,
        validUntil: validUntil,
        ridesRemaining: ridesRemaining,
        isOffline: isOffline,
      );

  factory ValidationResult.invalid({required String reason}) =>
      ValidationResult._(valid: false, reason: reason);

  String get reasonKo {
    switch (reason) {
      case 'EXPIRED':
        return '패스가 만료되었습니다';
      case 'USED_UP':
        return '탑승 횟수를 모두 사용했습니다';
      case 'NOT_FOUND':
        return '유효하지 않은 패스입니다';
      case 'INVALID_QR':
        return 'QR 코드를 읽을 수 없습니다';
      case 'NOT_IN_CACHE':
        return '오프라인 상태: 저장된 패스 정보가 없습니다';
      default:
        return '검증에 실패했습니다';
    }
  }
}

class ValidationService {
  final OfflineCache _cache;
  ValidationService(this._cache);

  Future<ValidationResult> validate({
    required String qrRaw,
    required String busRoute,
    required String deviceId,
  }) async {
    // QR 파싱
    late Map<String, dynamic> qrData;
    try {
      qrData = jsonDecode(qrRaw) as Map<String, dynamic>;
    } catch (_) {
      return ValidationResult.invalid(reason: 'INVALID_QR');
    }

    final passId = qrData['pass_id'] as String?;
    if (passId == null) return ValidationResult.invalid(reason: 'INVALID_QR');

    final hasNetwork = await _checkNetwork();
    if (hasNetwork) {
      return _validateOnline(passId, busRoute, deviceId);
    } else {
      return _validateOffline(passId, qrData);
    }
  }

  Future<bool> _checkNetwork() async {
    final result = await Connectivity().checkConnectivity();
    return result != ConnectivityResult.none;
  }

  Future<ValidationResult> _validateOnline(
    String passId,
    String busRoute,
    String deviceId,
  ) async {
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('validatePass')
          .call({
        'pass_id': passId,
        'bus_route': busRoute,
        'device_id': deviceId,
      });

      final data = result.data as Map<String, dynamic>;

      if (data['valid'] == true) {
        final validUntil = DateTime.parse(data['valid_until'] as String);
        await _cache.cachePass(passId, {
          'pass_name': data['pass_name'],
          'valid_until': data['valid_until'],
          'rides_remaining': data['rides_remaining'],
        });
        return ValidationResult.valid(
          passName: data['pass_name'] as String,
          validUntil: validUntil,
          ridesRemaining: data['rides_remaining'] as int?,
        );
      } else {
        return ValidationResult.invalid(reason: data['reason'] as String? ?? 'UNKNOWN');
      }
    } catch (e) {
      return ValidationResult.invalid(reason: 'SERVER_ERROR');
    }
  }

  Future<ValidationResult> _validateOffline(
    String passId,
    Map<String, dynamic> qrData,
  ) async {
    final cached = _cache.getPass(passId);
    if (cached == null) {
      return ValidationResult.invalid(reason: 'NOT_IN_CACHE');
    }

    final validUntil = DateTime.parse(qrData['valid_until'] as String);
    if (validUntil.isBefore(DateTime.now())) {
      return ValidationResult.invalid(reason: 'EXPIRED');
    }

    await _cache.saveOfflineRide(passId, DateTime.now());

    return ValidationResult.valid(
      passName: cached['pass_name'] as String? ?? passId,
      validUntil: validUntil,
      isOffline: true,
    );
  }
}
