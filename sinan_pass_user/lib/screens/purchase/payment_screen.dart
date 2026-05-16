import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import '../../core/constants.dart';
import '../../models/pass.dart';
import '../../models/pass_type.dart';
import '../../providers/pass_types_provider.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final String passTypeId;
  const PaymentScreen({super.key, required this.passTypeId});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  int _selectedMethod = 0; // 0=카카오페이, 1=신용카드, 2=토스페이
  bool _isProcessing = false;

  Future<void> _processPayment(PassType passType) async {
    setState(() => _isProcessing = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('로그인 필요');
      final idToken = await user.getIdToken(true);

      final resp = await http.post(
        Uri.parse('https://us-central1-pass-513be.cloudfunctions.net/createPass'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({
          'pass_type_id': widget.passTypeId,
          'payment_tid': 'TEST_TID_${DateTime.now().millisecondsSinceEpoch}',
          'payment_amount': passType.price,
        }),
      ).timeout(const Duration(seconds: 30));

      if (resp.statusCode != 200) {
        final errBody = jsonDecode(resp.body);
        throw Exception(errBody['error']?['message'] ?? '결제 오류 (${resp.statusCode})');
      }

      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final passData = body['result']['pass'] as Map<String, dynamic>;

      DateTime parseField(dynamic v) {
        if (v is String) return DateTime.parse(v);
        if (v is Map) {
          final seconds = (v['_seconds'] as num?)?.toInt() ?? 0;
          return DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
        }
        return DateTime.now();
      }

      final pass = Pass(
        id: passData['id'] as String,
        userId: passData['user_id'] as String,
        passTypeId: passData['pass_type_id'] as String,
        passTypeName: passType.name,
        status: passData['status'] as String,
        validFrom: parseField(passData['valid_from']),
        validUntil: parseField(passData['valid_until']),
        ridesUsed: 0,
        maxRides: passData['max_rides'] as int?,
        createdAt: DateTime.now(),
      );

      if (mounted) context.pushReplacement('/qr', extra: pass);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('결제 실패: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final passTypesAsync = ref.watch(passTypesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('결제')),
      body: passTypesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (types) {
          final passType = types.firstWhere((t) => t.id == widget.passTypeId);
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _OrderSummary(passType: passType),
                      const SizedBox(height: 24),
                      const Text('결제 수단', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      _PaymentMethodTile(
                        label: '카카오페이',
                        icon: Icons.chat_bubble,
                        iconColor: const Color(0xFF3A1D1D),
                        bgColor: const Color(0xFFFEE500),
                        isSelected: _selectedMethod == 0,
                        onTap: () => setState(() => _selectedMethod = 0),
                      ),
                      const SizedBox(height: 8),
                      _PaymentMethodTile(
                        label: '신용카드 (준비 중)',
                        icon: Icons.credit_card,
                        iconColor: AppColors.textSecondary,
                        bgColor: Colors.grey.shade100,
                        isSelected: _selectedMethod == 1,
                        onTap: null,
                      ),
                      const SizedBox(height: 8),
                      _PaymentMethodTile(
                        label: '토스페이 (준비 중)',
                        icon: Icons.account_balance_wallet,
                        iconColor: AppColors.textSecondary,
                        bgColor: Colors.grey.shade100,
                        isSelected: _selectedMethod == 2,
                        onTap: null,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                child: ElevatedButton(
                  onPressed: _isProcessing
                      ? null
                      : () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('결제 확인'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('상품: ${passType.name}'),
                                  const SizedBox(height: 6),
                                  Text('금액: ${passType.priceFormatted}'),
                                  const SizedBox(height: 6),
                                  const Text('결제 수단: 카카오페이'),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('취소'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('결제하기'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true && mounted) {
                            _processPayment(passType);
                          }
                        },
                  child: _isProcessing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text('${passType.priceFormatted} 결제하기'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  final PassType passType;
  const _OrderSummary({required this.passType});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('주문 내역', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(passType.name, style: const TextStyle(fontSize: 15)),
              Text(passType.priceFormatted,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.accent)),
            ],
          ),
          const SizedBox(height: 8),
          Text(passType.description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final bool isSelected;
  final VoidCallback? onTap;

  const _PaymentMethodTile({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(color: onTap == null ? AppColors.textSecondary : AppColors.textPrimary))),
            if (isSelected) const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}
