import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../themes/app_colors.dart';
import '../../utils/error_messages.dart';

/// Displayed when Supabase or Firebase FCM fails to initialise on app launch.
class SupabaseSetupScreen extends StatelessWidget {
  const SupabaseSetupScreen({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      ),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.warning,
                      size: 36,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Backend Setup Required',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  '${AppConfig.appName} could not connect to Supabase or Firebase FCM. '
                  'Please check your project credentials.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        // The raw text is for whoever is wiring the project
                        // up; anyone else gets the plain-English version.
                        kDebugMode ? error.toString() : AppError.message(error),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Setup steps:',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text('1. Create a Supabase project at supabase.com'),
                const Text(
                  '2. Run docs/SUPABASE_SCHEMA.sql in Supabase SQL Editor',
                ),
                const Text(
                  '3. Configure supabaseUrl and supabaseAnonKey in lib/config/app_config.dart',
                ),
                const Text(
                  '4. Set up Firebase Project & place google-services.json / GoogleService-Info.plist for FCM',
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
