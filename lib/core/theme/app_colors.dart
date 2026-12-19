import 'package:flutter/material.dart';

abstract final class AppColors {
  // Backgrounds & Surfaces (Figma Deep Space Dark Palette)
  static const Color background = Color(0xFF0B0D14);
  static const Color surface = Color(0xFF121521);
  static const Color surfaceElevated = Color(0xFF1B2032);
  static const Color surfaceCard = Color(0xFF151926);
  static const Color border = Color(0xFF23283D);
  static const Color borderSubtle = Color(0xFF191D2C);

  // Brand Accents (Figma Periwinkle / Indigo Glow)
  static const Color primary = Color(0xFF7B7DFF);
  static const Color primaryLight = Color(0xFF9EA0FF);
  static const Color primaryDark = Color(0xFF5D5FEF);
  static const Color primaryContainer = Color(0xFF202247);
  static const Color onPrimary = Color(0xFF0B0D14);

  // Mint Emerald (Positive / Copilot Active / Savings / Safe Track)
  static const Color mint = Color(0xFF2DD49F);
  static const Color mintContainer = Color(0xFF112C26);

  // Financial Semantics
  static const Color income = Color(0xFF2DD49F);
  static const Color incomeContainer = Color(0xFF112C26);
  static const Color expense = Color(0xFFF87171);
  static const Color expenseContainer = Color(0xFF331B24);
  static const Color transfer = Color(0xFF60A5FA);
  static const Color transferContainer = Color(0xFF182847);
  static const Color cyan = Color(0xFF38BDF8);

  // Feedback & Warnings
  static const Color warning = Color(0xFFFBBF24);
  static const Color warningContainer = Color(0xFF332815);
  static const Color error = Color(0xFFF87171);
  static const Color success = Color(0xFF2DD49F);

  // Neutral Typography
  static const Color textPrimary = Color(0xFFF4F7FA);
  static const Color textSecondary = Color(0xFF9BA4B8);
  static const Color textMuted = Color(0xFF6B748B);
  static const Color textInverse = Color(0xFF0B0D14);

  // Light Theme Surfaces & Neutral Typography
  static const Color lightBackground = Color(0xFFF4F6FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEEF1F8);
  static const Color lightSurfaceCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E6F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF64748B);

  // Adaptive helpers for Dark / Light theme support
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color adaptiveBackground(BuildContext context) =>
      isDark(context) ? background : lightBackground;

  static Color adaptiveSurface(BuildContext context) =>
      isDark(context) ? surface : lightSurface;

  static Color adaptiveCard(BuildContext context) =>
      isDark(context) ? surfaceCard : lightSurfaceCard;

  static Color adaptiveElevated(BuildContext context) =>
      isDark(context) ? surfaceElevated : lightSurfaceElevated;

  static Color adaptiveBorder(BuildContext context) =>
      isDark(context) ? border : lightBorder;

  static Color adaptiveTextPrimary(BuildContext context) =>
      isDark(context) ? textPrimary : lightTextPrimary;

  static Color adaptiveTextSecondary(BuildContext context) =>
      isDark(context) ? textSecondary : lightTextSecondary;

  static Color adaptiveTextMuted(BuildContext context) =>
      isDark(context) ? textMuted : lightTextMuted;
}
