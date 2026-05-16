import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';

class DriverLoginScreen extends StatefulWidget {
  const DriverLoginScreen({super.key});

  @override
  State<DriverLoginScreen> createState() => _DriverLoginScreenState();
}

class _DriverLoginScreenState extends State<DriverLoginScreen> {
  final _deviceIdController = TextEditingController();
  final _pinController = TextEditingController();
  bool _isLoading = false;

  Future<void> _login() async {
    final deviceId = _deviceIdController.text.trim();
    final pin = _pinController.text.trim();

    if (deviceId.isEmpty || pin.isEmpty) {
      _showError('기기 ID와 PIN을 입력해주세요.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      // 1. 익명 로그인 먼저 (Firestore 읽기 권한 획득)
      await FirebaseAuth.instance.signInAnonymously();

      // 2. 기기 정보 조회 및 PIN 검증
      final snap = await FirebaseFirestore.instance
          .collection('driver_devices')
          .doc(deviceId)
          .get();

      if (!snap.exists || snap.data()?['pin'] != pin || snap.data()?['is_active'] != true) {
        // PIN 불일치 시 익명 로그인 취소
        await FirebaseAuth.instance.signOut();
        _showError('기기 ID 또는 PIN이 올바르지 않습니다.');
        return;
      }

      final busRoute = snap.data()?['bus_route'] as String? ?? '';
      if (mounted) context.go('/scan/$busRoute/$deviceId');
    } catch (e) {
      await FirebaseAuth.instance.signOut();
      _showError('로그인에 실패했습니다: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(),
              const Text(
                '신안 패스\n기사 앱',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 48),
              _Field(controller: _deviceIdController, label: '기기 ID', hint: 'DEVICE-TEST-001'),
              const SizedBox(height: 16),
              _Field(controller: _pinController, label: 'PIN 코드', hint: '4자리', obscure: true),
              const SizedBox(height: 32),
              _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : ElevatedButton(
                      onPressed: _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('로그인', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final bool obscure;

  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    this.obscure = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.white38),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.white30),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.white),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }
}
