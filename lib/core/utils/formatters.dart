import 'package:intl/intl.dart';

/// Shared formatting helpers for session durations, telemetry, and dates.
abstract final class VoxoraFormatters {
  static final DateFormat _shortDate = DateFormat('MMM d, y');
  static final DateFormat _monthDay = DateFormat('MMM d');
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
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;
    if (hours > 0) {
      if (minutes == 0) return '${hours}h';
      return '${hours}h ${minutes}m';
    }
    if (minutes == 0) return '${seconds}s';
    if (seconds == 0) return '${minutes}m';
    return '${minutes}m ${seconds}s';
  }

  /// Formats a file size in kilobytes concisely (e.g., `284 KB` or `1.4 MB`).
  static String fileSizeKb(int kilobytes) {
    if (kilobytes >= 1024) {
      return '${(kilobytes / 1024).toStringAsFixed(1)} MB';
    }
    return '$kilobytes KB';
  }

  /// Formats a latency value in milliseconds (e.g., `240 ms`).
  static String latencyMs(int milliseconds) => '$milliseconds ms';

  /// Formats a score percentage (e.g., `84%`).
  static String percent(num value) => '${value.round()}%';

  /// Formats a score, or a dash when the session was not evaluated.
  static String score(int? value) => value == null ? '–' : percent(value);

  /// Formats a date as `Dec 20, 2026`.
  static String shortDate(DateTime dateTime) => _shortDate.format(dateTime);

  /// Formats a date as `Dec 20` for chart axes.
  static String monthDay(DateTime dateTime) => _monthDay.format(dateTime);

  /// Formats a timestamp as `Dec 20 · 18:30`.
  static String shortDateTime(DateTime dateTime) =>
      _shortDateTime.format(dateTime);
}
