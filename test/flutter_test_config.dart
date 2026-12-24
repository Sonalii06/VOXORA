import 'dart:async';

import 'package:voxora/core/utils/clock.dart';

/// Runs before every test file: fixes the greeting's time of day.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  voxoraClock = () => DateTime(2026, 12, 24, 9);
  await testMain();
}
