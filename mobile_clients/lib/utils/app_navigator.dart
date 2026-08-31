import 'package:flutter/material.dart';

/// Navigator key for code that has to route without a [BuildContext] —
/// notification taps arrive from the platform, not from the widget tree.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
