import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Pulsing NFC icon for an active read session (Helios-style, minimal).
class NfcPulseAnimation extends StatefulWidget {
  const NfcPulseAnimation({super.key, this.size = 120});

  final double size;

  @override
  State<NfcPulseAnimation> createState() => _NfcPulseAnimationState();
}

class _NfcPulseAnimationState extends State<NfcPulseAnimation> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outer = widget.size;
    final inner = outer * 0.52;
    return SizedBox(
      height: outer,
      child: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final scale = 0.78 + (t * 0.32);
            final opacity = (1 - t).clamp(0.0, 1.0);
            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity * 0.32,
                    child: Container(
                      width: outer * 0.72,
                      height: outer * 0.72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.gold.withValues(alpha: 0.85), width: 2),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: inner,
                  height: inner,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceMuted,
                    border: Border.all(color: AppColors.borderLight),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(Icons.nfc_rounded, color: AppColors.gold, size: inner * 0.48),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
