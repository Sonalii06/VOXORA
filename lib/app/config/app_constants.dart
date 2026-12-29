/// Core VOXORA application constants and route definitions.
abstract final class AppConstants {
  static const String appName = 'VOXORA';
  static const String tagline = 'Speak. Think. Prove.';

  /// Keep in sync with `version` in `pubspec.yaml`.
  static const String version = '1.2.0';
  static const String supportUrl = 'https://github.com/Sonalii06/VOXORA/issues';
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
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String forgotPassword = '/forgot-password';
  static const String newPassword = '/new-password';
  static const String onboarding = '/onboarding';
  static const String practice = '/practice';
  static const String privacy = '/privacy';
  static const String terms = '/terms';

  /// Pages open to everyone, signed in or not.
  static const Set<String> public = {privacy, terms};

  /// Pages that only make sense while signed out.
  static const Set<String> signedOut = {welcome, login, signup, forgotPassword};

  static String setupWithMode(String mode) => '$setup?mode=$mode';
  static String resumeInterview(String sessionId) =>
      '$interview?session=$sessionId';
  static String feedbackFor(String sessionId) => '$feedback/$sessionId';
}
