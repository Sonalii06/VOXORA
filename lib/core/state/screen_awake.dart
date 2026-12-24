import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps the display on during an interview. Does nothing unless `main()`
/// installs the platform implementation.
final keepScreenAwakeProvider = Provider<Future<void> Function(bool enabled)>(
  (ref) => (enabled) async {},
);
