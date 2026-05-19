import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Minimal white / off-white page background (no heavy gradients).
class LuxuryBackground extends StatelessWidget {
  const LuxuryBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.background,
            AppColors.backgroundSecondary,
          ],
        ),
      ),
      child: SafeArea(child: child),
    );
  }
}
