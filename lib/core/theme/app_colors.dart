import 'package:flutter/material.dart';

/// BudgetAI Design System color tokens aligned with the Figma Obsidian Glassmorphism spec.
abstract final class AppColors {
  // Backgrounds & Surfaces (Figma Dark Obsidian Palette)
  static const Color background = Color(0xFF0F131C);
  static const Color inputSurface = Color(0xFF0A0E17);
  static const Color surface = Color(0xFF181B25);
  static const Color surfaceElevated = Color(0xFF262A34);
  static const Color surfaceCard = Color(0xFF1C1F29);
  static const Color surfaceTag = Color(0xFF31353F);

  // Borders & Glass Highlights
  static const Color border = Color(0x4D464554); // rgba(70, 69, 84, 0.30)
  static const Color borderSubtle = Color(0x26464554); // rgba(70, 69, 84, 0.15)
  static const Color borderHeader = Color(0x33464554); // rgba(70, 69, 84, 0.20)
  static const Color glassBorder = Color(
    0x14FFFFFF,
  ); // rgba(255, 255, 255, 0.08)
  static const Color glassBorderSubtle = Color(
    0x12FFFFFF,
  ); // rgba(255, 255, 255, 0.07)
  static const Color glassFillTop = Color(
    0x0DFFFFFF,
  ); // rgba(255, 255, 255, 0.05)
  static const Color glassFillBottom = Color(
    0x03FFFFFF,
  ); // rgba(255, 255, 255, 0.01)
  static const Color dotInactive = Color(0xFF464554);

  // Brand Accents (Figma Indigo-Periwinkle Gradient)
  static const Color primary = Color(
    0xFF8083FF,
  ); // Gradient start / primary indigo
  static const Color primaryDark = Color(0xFF494BD6); // Gradient end
  static const Color primaryLight = Color(
    0xFFC0C1FF,
  ); // Links / active icons / highlights
  static const Color primaryContainer = Color(
    0x26C0C1FF,
  ); // rgba(192, 193, 255, 0.15)
  static const Color onPrimary = Color(
    0xFF1000A9,
  ); // Deep indigo ink on CTA gradient
  static const Color onPrimaryLight = Color(
    0xFFDFE2EF,
  ); // Light ink on dark/compact pills
  static const Color primaryGlow = Color(
    0x408083FF,
  ); // rgba(128, 131, 255, 0.25)
  static const Color aiCardBorder = Color(
    0x668083FF,
  ); // rgba(128, 131, 255, 0.40)
  static const Color aiCardGlow = Color(0x2E6366F1); // rgba(99, 102, 241, 0.18)

  // Financial Semantics (Figma Mint Emerald & Coral Red)
  static const Color mint = Color(0xFF4EDEA3);
  static const Color mintContainer = Color(
    0x1F4EDEA3,
  ); // rgba(78, 222, 163, 0.12)
  static const Color mintBorder = Color(0x404EDEA3); // rgba(78, 222, 163, 0.25)

  static const Color income = Color(0xFF4EDEA3);
  static const Color incomeContainer = Color(0x264EDEA3);
  static const Color expense = Color(0xFFFF516A);
  static const Color expenseSoft = Color(0xFFFFB4AB);
  static const Color expenseSoftContainer = Color(0x24FFB4AB);
  static const Color expenseSoftBorder = Color(0x4DFFB4AB);
  static const Color expenseContainer = Color(0x26FF516A);
  static const Color transfer = Color(0xFF8083FF);
  static const Color transferContainer = Color(0x268083FF);

  // Feedback & Warnings
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningContainer = Color(0x33F59E0B);
  static const Color error = Color(0xFFFF516A);
  static const Color success = Color(0xFF4EDEA3);

  // Neutral Typography (Figma Dark)
  static const Color textPrimary = Color(0xFFDFE2EF);
  static const Color textSecondary = Color(0xFFC7C4D7);
  static const Color textMuted = Color(0xFF908FA0);
  static const Color textInverse = Color(0xFF0F131C);

  // Pure Neutrals & Brand Accents
  static const Color white = Color(0xFFFFFFFF);
  static const Color googleBlue = Color(0xFF4285F4);
  static const Color scannerBgTop = Color(0xFF141927);
  static const Color scannerBgMid = Color(0xFF0A0E17);
  static const Color scannerBgBottom = Color(0xFF171830);

  // Light Theme Surfaces & Neutral Typography
  static const Color lightBackground = Color(0xFFF6F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E4F0);
  static const Color lightTextPrimary = Color(0xFF0F131C);
  static const Color lightTextSecondary = Color(0xFF4A4B60);
  static const Color lightTextMuted = Color(0xFF7B7C91);

  // Shared Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primary, primaryDark],
  );

  static const LinearGradient glassGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [glassFillTop, glassFillBottom],
  );

  static const LinearGradient aiCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.5, 1.0],
    colors: [
      Color(0xE61C1F29), // rgba(28, 31, 41, 0.90)
      Color(0xF2181B25), // rgba(24, 27, 37, 0.95)
      Color(0xFF0A0E17), // rgb(10, 14, 23)
    ],
  );
}
