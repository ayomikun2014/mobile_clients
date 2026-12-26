import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'access_denied_screen.dart';

/// Wraps admin-only screens with role verification.
class AdminGuard extends StatelessWidget {
  const AdminGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isAuthenticated) {
      return const AccessDeniedScreen(
        message: 'Please sign in as an administrator.',
      );
    }
    if (!auth.isAdmin) {
      return const AccessDeniedScreen(
        message: 'Administrator access is required.',
      );
    }
    return child;
  }
}
