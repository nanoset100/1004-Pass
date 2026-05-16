import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../models/pass_type.dart';

class PassTypeCard extends StatelessWidget {
  final PassType passType;
  final bool isSelected;
  final VoidCallback onTap;

  const PassTypeCard({
    super.key,
    required this.passType,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  passType.name,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.check_circle, color: AppColors.accentLight),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              passType.priceFormatted,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: isSelected ? AppColors.accentLight : AppColors.accent,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              passType.description,
              style: TextStyle(
                fontSize: 13,
                color: isSelected ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            _buildBadge(),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge() {
    final label = passType.maxRides != null ? '왕복 ${passType.maxRides}회' : '무제한';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? Colors.white24 : AppColors.bgLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$label · ${passType.durationText}',
        style: TextStyle(
          fontSize: 12,
          color: isSelected ? Colors.white : AppColors.textSecondary,
        ),
      ),
    );
  }
}
