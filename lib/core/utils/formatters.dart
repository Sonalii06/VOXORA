import 'package:intl/intl.dart';

/// Shared formatting helpers for session durations, telemetry, and dates.
abstract final class VoxoraFormatters {
  static final DateFormat _shortDate = DateFormat('MMM d, y');
  static final DateFormat _shortDateTime = DateFormat('MMM d · HH:mm');

  /// Formats a [Duration] as `MM:SS` (or `HH:MM:SS` when >= 1 hour).
  static String timer(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 86400 * 10);
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
    return '$mm:$ss';
  }

  /// Formats a [Duration] as a concise label such as `18m` or `12m 30s`.
  static String durationLabel(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    if (minutes == 0) return '${seconds}s';
    if (seconds == 0) return '${minutes}m';
    return '${minutes}m ${seconds}s';
  }

  /// Formats a latency value in milliseconds (e.g., `240 ms`).
  static String latencyMs(int milliseconds) => '$milliseconds ms';

  /// Formats a score percentage (e.g., `84%`).
  static String percent(num value) => '${value.round()}%';

  /// Formats a date as `Dec 20, 2026`.
  static String shortDate(DateTime dateTime) => _shortDate.format(dateTime);

  /// Formats a timestamp as `Dec 20 · 18:30`.
  static String shortDateTime(DateTime dateTime) =>
      _shortDateTime.format(dateTime);
}
