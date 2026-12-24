/// Validation for account forms.
abstract final class AuthValidators {
  static const int minPasswordLength = 8;
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? email(String? value) =>
      _email.hasMatch(value?.trim() ?? '') ? null : 'Enter your email address';

  static String? existingPassword(String? value) =>
      (value ?? '').isEmpty ? 'Enter your password' : null;

  static String? newPassword(String? value) =>
      (value ?? '').length < minPasswordLength
      ? 'Use at least $minPasswordLength characters'
      : null;
}
