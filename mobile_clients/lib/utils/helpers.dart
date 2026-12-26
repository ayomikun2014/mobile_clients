import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../themes/app_colors.dart';
import 'error_messages.dart';

/// Shared helper utilities for formatting, navigation, and UI feedback.
class Helpers {
  Helpers._();

  static final dateFormat = DateFormat('dd MMM yyyy');
  static final dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');
  static final timeFormat = DateFormat('hh:mm a');
  static final currencyFormat = NumberFormat.currency(
    symbol: '₦',
    decimalDigits: 0,
  );

  static String formatDate(DateTime date) => dateFormat.format(date);

  static String formatDateTime(DateTime date) => dateTimeFormat.format(date);

  static String formatCurrency(double amount) => currencyFormat.format(amount);

  /// Haversine distance in kilometres between two coordinates.
  static double distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  static double _toRadians(double degree) => degree * pi / 180;

  static String formatDistance(double km) {
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  static Future<void> launchPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  static Future<void> launchSms(String phone, [String? body]) async {
    final uri = Uri(
      scheme: 'sms',
      path: phone,
      queryParameters: body != null ? {'body': body} : null,
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  static Future<void> openMapsNavigation(
    double lat,
    double lng, [
    String? label,
  ]) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'
      '${label != null ? '&destination_place_id=$label' : ''}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  static void showSnack(
    BuildContext context,
    String message, {
    bool isError = false,
    bool isSuccess = false,
  }) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? AppColors.error
            : isSuccess
            ? AppColors.success
            : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  static Future<bool> showConfirmDialog(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: isDestructive
                ? ElevatedButton.styleFrom(backgroundColor: AppColors.error)
                : null,
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Shows a modal bottom sheet that always spans the full screen width,
  /// anchored to the bottom, with only the top corners rounded, and its
  /// content kept clear of the Android navigation bar.
  ///
  /// Plain [showModalBottomSheet] adapts to a centered, all-corners-rounded
  /// card with margins on every side once Material 3 considers the screen
  /// "large" (e.g. tablets, landscape, or a wide browser window). A
  /// `constraints: BoxConstraints(maxWidth: ...)` alone doesn't fix that —
  /// it only caps the width, leaving `minWidth` at its 0 default, so the
  /// sheet just shrink-wraps to its content instead of stretching. Passing
  /// a *tight* width (min == max == the screen width) is what actually
  /// forces full width.
  static Future<T?> showAppBottomSheet<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool isScrollControlled = false,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      constraints: BoxConstraints(minWidth: width, maxWidth: width),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(child: builder(ctx)),
    );
  }

  static IconData categoryIcon(String iconName) {
    const map = <String, IconData>{
      'plumbing': Icons.plumbing,
      'electrical_services': Icons.electrical_services,
      'carpenter': Icons.carpenter,
      'format_paint': Icons.format_paint,
      'build': Icons.build,
      'car_repair': Icons.car_repair,
      'roofing': Icons.roofing,
      'grid_on': Icons.grid_on,
      'foundation': Icons.foundation,
      'power': Icons.power,
      'ac_unit': Icons.ac_unit,
      'solar_power': Icons.solar_power,
      'cleaning_services': Icons.cleaning_services,
      'chair': Icons.chair,
      'water_drop': Icons.water_drop,
      'checkroom': Icons.checkroom,
      'style': Icons.style,
      'face': Icons.face,
      'brush': Icons.brush,
      'phone_android': Icons.phone_android,
      'computer': Icons.computer,
      'camera_alt': Icons.camera_alt,
      'celebration': Icons.celebration,
      'handyman': Icons.handyman,
    };
    return map[iconName] ?? Icons.handyman;
  }

  static String greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Kept for callers that still reference it: the wording now comes from
  /// [AppError], so there is one place that decides what a user reads. The
  /// old version only stripped a few prefixes off the raw text and still
  /// put lines like "new row violates row-level security policy" on screen.
  static String cleanErrorMessage(Object error) => AppError.message(error);
}
