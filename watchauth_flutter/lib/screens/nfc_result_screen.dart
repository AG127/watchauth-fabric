import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/luxury_background.dart';
import '../widgets/primary_button.dart';

class NfcResultScreen extends StatelessWidget {
  const NfcResultScreen({
    super.key,
    required this.authentic,
    required this.title,
    required this.subtitle,
  });

  final bool authentic;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final accent = authentic ? AppColors.success : AppColors.danger;
    final icon = authentic ? Icons.verified_rounded : Icons.warning_rounded;
    return Scaffold(
      body: LuxuryBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height - 40),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                          color: AppColors.textPrimary,
                          tooltip: 'Close',
                        ),
                        const Spacer(),
                      ],
                    ),
                    const Spacer(),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.86, end: 1),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      builder: (context, v, child) => Transform.scale(scale: v, child: child),
                      child: GlassCard(
                        borderRadius: 26,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Container(
                              width: 74,
                              height: 74,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: accent.withValues(alpha: 0.8), width: 2),
                                boxShadow: [
                                  BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 30, spreadRadius: 2),
                                ],
                              ),
                              child: Icon(icon, color: accent, size: 40),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              subtitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: _pill(
                                    label: 'Authentic',
                                    active: authentic,
                                    color: AppColors.success,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _pill(
                                    label: 'Counterfeit',
                                    active: !authentic,
                                    color: AppColors.danger,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    PrimaryButton(
                      label: 'Done',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill({required String label, required bool active, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: active ? color.withValues(alpha: 0.8) : AppColors.borderLight),
        color: active ? color.withValues(alpha: 0.12) : AppColors.surfaceMuted,
        boxShadow: active
            ? [
                BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 10)),
              ]
            : null,
      ),
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

