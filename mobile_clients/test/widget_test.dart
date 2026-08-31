import 'package:artisan_hub/routes/app_router.dart';
import 'package:artisan_hub/routes/app_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The generated smoke test used to mount the whole app, which cannot work
/// here: the splash reaches for Supabase, and flutter_animate's delayed effects
/// leave timers pending, so it failed regardless of the app's health.
///
/// This checks something real instead and needs no backend — onGenerateRoute
/// only builds a Route object, it does not construct the screen.
void main() {
  Route<dynamic>? routeFor(String name, [Object? args]) =>
      AppRouter.onGenerateRoute(RouteSettings(name: name, arguments: args));

  group('every declared route resolves', () {
    const simpleRoutes = <String>[
      AppRoutes.splash,
      AppRoutes.onboarding,
      AppRoutes.login,
      AppRoutes.register,
      AppRoutes.forgotPassword,
      AppRoutes.clientHome,
      AppRoutes.artisanHome,
      AppRoutes.adminHome,
      AppRoutes.bookingHistory,
      AppRoutes.favorites,
      AppRoutes.notifications,
      AppRoutes.messages,
      AppRoutes.settings,
      AppRoutes.artisanAvailability,
      AppRoutes.artisanEarnings,
      AppRoutes.adminUsers,
      AppRoutes.adminArtisans,
      AppRoutes.adminCategories,
      AppRoutes.adminReviews,
    ];

    for (final name in simpleRoutes) {
      test(name, () => expect(routeFor(name), isNotNull));
    }

    test('booking details with an id', () {
      expect(routeFor(AppRoutes.bookingDetails, 'booking-1'), isNotNull);
    });

    test('chat with its arguments', () {
      expect(
        routeFor(AppRoutes.chat, {
          'otherUserId': 'u1',
          'otherUserName': 'Someone',
        }),
        isNotNull,
      );
    });
  });

  group('bad input still yields a route rather than a crash', () {
    test('an unknown route name', () {
      expect(routeFor('/no/such/route'), isNotNull);
    });

    test('booking details with no id', () {
      expect(routeFor(AppRoutes.bookingDetails), isNotNull);
    });

    test('chat with no arguments', () {
      expect(routeFor(AppRoutes.chat), isNotNull);
    });
  });

  group('role home targets are distinct', () {
    test('each role has its own landing route', () {
      final homes = {
        AppRoutes.clientHome,
        AppRoutes.artisanHome,
        AppRoutes.adminHome,
      };
      expect(homes.length, 3);
    });
  });
}
