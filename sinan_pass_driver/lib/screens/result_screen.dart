import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../core/constants.dart';
import '../services/validation_service.dart';

class ResultScreen extends StatefulWidget {
  final ValidationResult result;
  const ResultScreen({super.key, required this.result});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isValid = widget.result.valid;
    final bgColor = isValid ? AppColors.success : AppColors.error;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isValid ? Icons.check_circle : Icons.cancel,
                  color: Colors.white,
                  size: 100,
                ),
                const SizedBox(height: 24),
                Text(
                  isValid ? '탑승 승인' : '탑승 거부',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                if (isValid) ...[
                  Text(
                    widget.result.passName ?? '',
                    style: const TextStyle(color: Colors.white, fontSize: 20),
                  ),
                  const SizedBox(height: 8),
                  if (widget.result.validUntil != null)
                    Text(
                      '${DateFormat('MM.dd HH:mm').format(widget.result.validUntil!)}까지',
                      style: const TextStyle(color: Colors.white70, fontSize: 15),
                    ),
                  if (widget.result.ridesRemaining != null)
                    Text(
                      '잔여 ${widget.result.ridesRemaining}회',
                      style: const TextStyle(color: Colors.white70, fontSize: 15),
                    ),
                  if (widget.result.isOffline)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '오프라인 검증',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                ] else
                  Text(
                    widget.result.reasonKo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                const SizedBox(height: 40),
                const Text(
                  '잠시 후 자동으로 돌아갑니다',
                  style: TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
