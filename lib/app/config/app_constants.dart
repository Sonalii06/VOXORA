/// Core VOXORA application constants and route definitions.
abstract final class AppConstants {
  static const String appName = 'VOXORA';
  static const String tagline = 'Speak. Think. Prove.';
}

abstract final class AppRoutes {
  static const String home = '/';
  static const String setup = '/setup';
  static const String history = '/history';
  static const String profile = '/profile';
  static const String interview = '/interview';
  static const String feedback = '/feedback';

  static String feedbackFor(String sessionId) => '$feedback/$sessionId';
}
