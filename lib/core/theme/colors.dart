import 'package:flutter/material.dart';

class AppColors {
  // Brand colors
  static const Color primary = Color(0xFF0D9488); // Teal 600
  static const Color primaryDark = Color(0xFF0F766E); // Teal 700
  static const Color primaryLight = Color(0xFF2DD4BF); // Teal 400
  static const Color primaryContainer = Color(0xFFCCFBF1); // Teal 100
  static const Color onPrimaryContainer = Color(0xFF115E59); // Teal 800

  static const Color secondary = Color(0xFF0284C7); // Sky 600
  static const Color secondaryLight = Color(0xFF38BDF8); // Sky 400
  static const Color secondaryContainer = Color(0xFFE0F2FE); // Sky 100

  // Neutral colors
  static const Color background = Color(0xFFFAFAF9); // Stone 50
  static const Color surface = Color(0xFFFFFFFF); // Pure White
  static const Color onBackground = Color(0xFF1C1917); // Stone 900
  static const Color onSurface = Color(0xFF1C1917);
  static const Color border = Color(0xFFE7E5E4); // Stone 200
  static const Color hint = Color(0xFF78716C); // Stone 500

  // Dark Mode colors
  static const Color backgroundDark = Color(0xFF0C0A09); // Stone 950
  static const Color surfaceDark = Color(0xFF1C1917); // Stone 900
  static const Color onBackgroundDark = Color(0xFFF5F5F4); // Stone 100
  static const Color onSurfaceDark = Color(0xFFF5F5F4);
  static const Color borderDark = Color(0xFF292524); // Stone 800

  // Adherence States (Critical for Adherence-first app)
  static const Color taken = Color(0xFF10B981); // Emerald 500
  static const Color missed = Color(0xFFEF4444); // Red 500
  static const Color pending = Color(0xFFF59E0B); // Amber 500
  static const Color skipped = Color(0xFF6B7280); // Gray 500

  // Gradients for progress
  static const Gradient primaryGradient = LinearGradient(
    colors: [primary, Color(0xFF0284C7)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const Gradient goldGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
