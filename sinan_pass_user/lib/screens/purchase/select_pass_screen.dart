import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/pass_types_provider.dart';
import '../../widgets/pass_type_card.dart';

class SelectPassScreen extends ConsumerStatefulWidget {
  const SelectPassScreen({super.key});

  @override
  ConsumerState<SelectPassScreen> createState() => _SelectPassScreenState();
}

class _SelectPassScreenState extends ConsumerState<SelectPassScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final passTypesAsync = ref.watch(passTypesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('패스 선택')),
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
                child: const Text('다음'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
