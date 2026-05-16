import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/my_passes_provider.dart';
import '../../providers/pass_types_provider.dart';
import '../../models/pass.dart';
import '../../widgets/pass_type_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          _HomeTab(),
          _MyPassTab(),
          _PurchaseTab(),
          _InfoTab(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: '홈'),
          BottomNavigationBarItem(icon: Icon(Icons.confirmation_number_outlined), label: '내 패스'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_cart_outlined), label: '구매'),
          BottomNavigationBarItem(icon: Icon(Icons.info_outline), label: '이용 안내'),
        ],
      ),
    );
  }
}

class _HomeTab extends ConsumerWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    final passesAsync = ref.watch(myPassesProvider);
    final today = DateFormat('yyyy.MM.dd (E)', 'ko_KR').format(DateTime.now());

    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        title: const Text('신안 패스'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '안녕하세요, ${(user?.displayName?.isNotEmpty ?? false) ? user!.displayName! : '여행자'}님',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(today, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 24),
            passesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('오류: $e'),
              data: (passes) {
                final active = passes.where((p) => p.isActive).toList();
                if (active.isEmpty) {
                  return _NoBpassCard(onTap: () => context.go('/select-pass'));
                }
                return _ActivePassCard(pass: active.first);
              },
            ),
            const SizedBox(height: 28),
            const Text(
              '운행 노선',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ..._routes.map((r) => _RouteItem(route: r)),
          ],
        ),
      ),
    );
  }

  static const _routes = [
    ('1004', '1004번 (압해-목포)', '신안군청 ↔ 목포터미널'),
    ('2001', '2001번 (자은-목포)', '자은도 ↔ 목포터미널'),
    ('2004', '2004번 (안좌-목포)', '안좌도 ↔ 목포터미널'),
    ('3004', '3004번 (임자-목포)', '임자도 ↔ 목포터미널'),
    ('P001', '퍼플섬 전용',        '암태 ↔ 퍼플교(두리)'),
  ];
}

class _NoBpassCard extends StatelessWidget {
  final VoidCallback onTap;
  const _NoBpassCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          const Icon(Icons.confirmation_number_outlined, size: 48, color: AppColors.textSecondary),
          const SizedBox(height: 12),
          const Text('유효한 패스가 없습니다', style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: onTap, child: const Text('패스 구매하기')),
        ],
      ),
    );
  }
}

class _ActivePassCard extends StatelessWidget {
  final Pass pass;
  const _ActivePassCard({required this.pass});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/qr', extra: pass),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  pass.passTypeName,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('유효', style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${DateFormat('MM.dd HH:mm').format(pass.validUntil)}까지',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            Text(
              pass.ridesText,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 16),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.qr_code, color: Colors.white54, size: 16),
                SizedBox(width: 6),
                Text('탭하여 QR 보기', style: TextStyle(color: Colors.white54, fontSize: 13)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteItem extends StatelessWidget {
  final (String, String, String) route;
  const _RouteItem({required this.route});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(route.$1, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(route.$2, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                Text(route.$3, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MyPassTab extends ConsumerWidget {
  const _MyPassTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const MyPassesPlaceholder();
  }
}

class MyPassesPlaceholder extends StatelessWidget {
  const MyPassesPlaceholder({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('내 패스')),
      body: const Center(child: Text('내 패스 화면')),
    );
  }
}

class _PurchaseTab extends ConsumerStatefulWidget {
  const _PurchaseTab();
  @override
  ConsumerState<_PurchaseTab> createState() => _PurchaseTabState();
}

class _PurchaseTabState extends ConsumerState<_PurchaseTab> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final passTypesAsync = ref.watch(passTypesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('패스 구매')),
      body: passTypesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('불러올 수 없습니다: $e')),
        data: (types) => Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: types.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => PassTypeCard(
                  passType: types[i],
                  isSelected: _selectedId == types[i].id,
                  onTap: () => setState(() => _selectedId = types[i].id),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: ElevatedButton(
                onPressed: _selectedId == null
                    ? null
                    : () => context.push('/payment', extra: _selectedId),
                child: const Text('결제하기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTab extends ConsumerWidget {
  const _InfoTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('이용 안내')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('신안군 공영버스 이용 안내', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('• 패스 구매 후 QR코드를 버스 기사에게 보여주세요.'),
            const SizedBox(height: 8),
            const Text('• 1일권: 구매 당일 자정까지 무제한 탑승'),
            const SizedBox(height: 8),
            const Text('• 3일권: 구매 후 72시간 무제한 탑승'),
            const SizedBox(height: 8),
            const Text('• 퍼플섬 왕복: 1회 왕복 탑승 가능'),
            const SizedBox(height: 8),
            const Text('• 문의: 신안군청 교통과 061-240-8114'),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await ref.read(authProvider).signOut();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.logout, color: AppColors.error),
                label: const Text('로그아웃', style: TextStyle(color: AppColors.error)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.error),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
