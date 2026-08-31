import 'package:flutter/material.dart';

/// Brand colour tokens for light and dark themes.
///
/// Palette: deep teal primary (trust / trades) with warm amber accents
/// for CTAs — avoids generic purple AI-default aesthetics.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF0F6E56);
  static const Color primaryDark = Color(0xFF0A4D3C);
  static const Color primaryLight = Color(0xFF2A9D7A);
  static const Color secondary = Color(0xFFE8A317);
  static const Color secondaryDark = Color(0xFFC4860C);

  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF9A825);
  static const Color error = Color(0xFFC62828);
  static const Color info = Color(0xFF1565C0);

  static const Color lightBackground = Color(0xFFF7F9F8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF1A2E28);
  static const Color lightTextSecondary = Color(0xFF5A6F68);
  static const Color lightBorder = Color(0xFFD7E3DE);

  static const Color darkBackground = Color(0xFF0D1A16);
  static const Color darkSurface = Color(0xFF15261F);
  static const Color darkText = Color(0xFFE8F2EE);
  static const Color darkTextSecondary = Color(0xFFA3B8B0);
  static const Color darkBorder = Color(0xFF2A3F36);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryLight],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0A4D3C), Color(0xFF0F6E56), Color(0xFF1A8F6E)],
  );

  static Color statusColor(String status) {
    switch (status) {
      case 'pending':
        return warning;
      case 'accepted':
      case 'approved':
        return info;
      case 'in_progress':
        return primary;
      case 'completed':
        return success;
      case 'rejected':
      case 'cancelled':
      case 'suspended':
        return error;
      case 'rescheduled':
        return secondaryDark;
      default:
        return lightTextSecondary;
    }
  }
}
