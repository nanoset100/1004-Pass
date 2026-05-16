import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/constants.dart';
import '../../models/pass.dart';
import '../../providers/my_passes_provider.dart';

class MyPassesScreen extends ConsumerWidget {
  const MyPassesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passesAsync = ref.watch(myPassesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('내 패스')),
      body: passesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('불러올 수 없습니다: $e')),
        data: (passes) {
          if (passes.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.confirmation_number_outlined, size: 64, color: AppColors.textSecondary),
                  SizedBox(height: 16),
                  Text('구매한 패스가 없습니다', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: passes.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _PassCard(pass: passes[i]),
          );
        },
      ),
    );
  }
}

class _PassCard extends StatelessWidget {
  final Pass pass;
  const _PassCard({required this.pass});

  @override
  Widget build(BuildContext context) {
    final isActive = pass.isActive;

    return GestureDetector(
      onTap: isActive ? () => context.push('/qr', extra: pass) : null,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pass.passTypeName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isActive ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${DateFormat('yyyy.MM.dd HH:mm').format(pass.validUntil)}까지',
                    style: TextStyle(
                      fontSize: 12,
                      color: isActive ? Colors.white70 : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    pass.ridesText,
                    style: TextStyle(
                      fontSize: 12,
                      color: isActive ? Colors.white70 : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isActive ? AppColors.success : AppColors.error,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isActive ? '유효' : '만료',
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
