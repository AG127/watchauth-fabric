import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Premium result surface for NFC verification outcomes.
class ResultCard extends StatelessWidget {
  const ResultCard._({
    required this.accent,
    required this.icon,
    required this.title,
    required this.child,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final Widget child;

  factory ResultCard.authentic({
    required String watchId,
    required String brand,
    required String model,
    required String owner,
    required String timestamp,
  }) {
    return ResultCard._(
      accent: AppColors.success,
      icon: Icons.verified_rounded,
      title: 'Authentic Watch',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _row('Watch ID', watchId),
          _row('Brand', brand),
          _row('Model', model),
          _row('Owner', owner),
          _row('Timestamp', timestamp),
        ],
      ),
    );
  }

  factory ResultCard.counterfeit() {
    return ResultCard._(
      accent: AppColors.danger,
      icon: Icons.warning_rounded,
      title: 'Counterfeit Detected',
      child: Text(
        'This watch is not registered in the system',
        style: TextStyle(
          color: AppColors.textSecondary,
          height: 1.45,
          fontSize: 15,
        ),
      ),
    );
  }

  static Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accent, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            height: 3,
            width: 48,
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}
