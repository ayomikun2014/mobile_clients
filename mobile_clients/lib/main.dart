import 'package:device_preview/device_preview.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'config/app_config.dart';
import 'firebase/firebase_options.dart';
import 'screens/common/supabase_setup_screen.dart';
import 'services/notification_service.dart';
import 'utils/app_error_guard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Installed before anything can fail: replaces Flutter's red error screen
  // and swallows the background Supabase token-refresh errors that fire
  // whenever the device is offline.
  AppErrorGuard.install();

  Object? initError;
  try {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );

    try {
      // On Android and iOS the native config file (google-services.json /
      // GoogleService-Info.plist) is the source of truth, so dropping that file
      // in is all the setup push needs — no credentials in Dart. Web has no
      // such file and still needs the values in DefaultFirebaseOptions.
      if (kIsWeb) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      } else {
        await Firebase.initializeApp();
      }
      await NotificationService().init();
    } catch (e) {
      debugPrint('Firebase FCM init warning (push notifications disabled): $e');
    }
  } catch (e) {
    initError = e;
    debugPrint('Supabase init failed: $e');
  }

  final app = initError != null
      ? SupabaseSetupScreen(error: initError)
      : const ArtisanHubApp();

  if (kIsWeb && kDebugMode) {
    runApp(DevicePreview(enabled: true, builder: (_) => app));
  } else {
    runApp(app);
  }
}
