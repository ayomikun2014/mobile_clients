import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/app_config.dart';
import '../../config/constants.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';

/// Entry splash screen — resolves onboarding and auth state before routing.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  /// Held so it can be cancelled: an uncancellable Future.delayed kept running
  /// after the screen was disposed.
  Timer? _bootTimer;

  @override
  void initState() {
    super.initState();
    _bootTimer = Timer(const Duration(milliseconds: 2800), _bootstrap);
  }

  @override
  void dispose() {
    _bootTimer?.cancel();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    final onboardingDone =
        prefs.getBool(AppConstants.prefOnboardingDone) ?? false;
    final auth = context.read<AuthProvider>();

    // Wait for the restored session to come through before deciding where to
    // go. Reading isAuthenticated straight away always saw null, so relaunching
    // the app dumped a signed-in user back on the login screen.
    try {
      await auth.ready.timeout(const Duration(seconds: 5));
    } on TimeoutException {
      debugPrint(
        'Auth state did not resolve in time; continuing as signed out.',
      );
    }

    if (!mounted) return;

    if (!onboardingDone) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.onboarding);
      return;
    }

    if (auth.isAuthenticated) {
      AppRoutes.navigateToRoleHome(context, auth);
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.darkBackground,
                    AppColors.primaryDark,
                    AppColors.darkBackground,
                  ],
                )
              : AppColors.heroGradient,
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.handyman_rounded,
                      size: 48,
                      color: Colors.white,
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 600.ms)
                  .scale(
                    begin: const Offset(0.6, 0.6),
                    end: const Offset(1, 1),
                    curve: Curves.easeOutBack,
                    duration: 800.ms,
                  ),
              const SizedBox(height: 28),
              Text(
                    AppConfig.appName,
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  )
                  .animate()
                  .fadeIn(delay: 300.ms, duration: 600.ms)
                  .slideY(begin: 0.3, end: 0, delay: 300.ms, duration: 600.ms),
              const SizedBox(height: 10),
              Text(
                    AppConfig.appTagline,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 15,
                    ),
                  )
                  .animate()
                  .fadeIn(delay: 500.ms, duration: 600.ms)
                  .slideY(begin: 0.2, end: 0, delay: 500.ms, duration: 600.ms),
              const Spacer(flex: 2),
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ).animate(onPlay: (c) => c.repeat()).fadeIn(delay: 800.ms),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
