import 'package:flutter/material.dart';

/// Minimal luxury / Helios-style white UI palette.
abstract final class AppColors {
  AppColors._();

  // Backgrounds
  static const background = Color(0xFFFFFFFF);
  static const backgroundSecondary = Color(0xFFF8F9FB);

  // Cards
  static const cardBackground = Color(0xFFFFFFFF);
  static const borderLight = Color(0xFFE5E7EB);

  /// Muted surfaces (chips, toggles).
  static const surfaceMuted = Color(0xFFF8F9FB);

  // Accents
  static const gold = Color(0xFFC9A14A);
  static const goldSoft = Color(0xFFE5D4A1);
  static const accentDark = Color(0xFF1A1A1A);

  // Text
  static const textPrimary = Color(0xFF111827);
  static const textSecondary = Color(0xFF6B7280);
  static const textHint = Color(0xFF9CA3AF);

  // Status
  static const success = Color(0xFF16A34A);
  static const danger = Color(0xFFDC2626);

  // Semantic aliases (used by legacy widget code)
  static const glassBorder = borderLight;
  static const glassFill = cardBackground;
  static Color get shadow => const Color(0xFF000000).withValues(alpha: 0.06);

  // Deprecated dark-theme names → map to light equivalents for any remaining refs
  static const navy = backgroundSecondary;
  static const deepNavy = backgroundSecondary;
  static const ink = background;
}
