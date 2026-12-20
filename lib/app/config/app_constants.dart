/// Core VOXORA application constants and route definitions.
abstract final class AppConstants {
  static const String appName = 'VOXORA';
  static const String tagline = 'Speak. Think. Prove.';
}

abstract final class AppRoutes {
  static const String home = '/';
  static const String setup = '/setup';
  static const String resume = '/setup/resume';
  static const String repository = '/setup/repository';
  static const String preferences = '/setup/preferences';
  static const String briefing = '/setup/briefing';
  static const String history = '/history';
  static const String performance = '/performance';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String interview = '/interview';
  static const String feedback = '/feedback';

  static String setupWithMode(String mode) => '$setup?mode=$mode';
  static String feedbackFor(String sessionId) => '$feedback/$sessionId';
}
