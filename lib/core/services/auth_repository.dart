import 'package:flutter/foundation.dart';

/// A signed-in account.
@immutable
class AuthUser {
  const AuthUser({required this.id, required this.email});

  final String id;
  final String email;

  @override
  bool operator ==(Object other) =>
      other is AuthUser && other.id == id && other.email == email;

  @override
  int get hashCode => Object.hash(id, email);
}

/// Current sign-in state.
@immutable
class AuthSession {
  const AuthSession({this.user, this.isRecoveringPassword = false});

  final AuthUser? user;

  /// Whether the user arrived from a password reset link.
  final bool isRecoveringPassword;

  @override
  bool operator ==(Object other) =>
      other is AuthSession &&
      other.user == user &&
      other.isRecoveringPassword == isRecoveringPassword;

  @override
  int get hashCode => Object.hash(user, isRecoveringPassword);
}

/// An account failure with a message that is safe to show.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => 'AuthFailure: $message';
}

/// Contract for account sign-in and lifecycle.
///
/// Methods throw [AuthFailure] when they do not succeed.
abstract interface class AuthRepository {
  /// `false` in demo mode, where the app is used without an account.
  bool get isEnabled;

  AuthSession get current;

  Stream<AuthSession> get changes;

  Future<void> signIn({required String email, required String password});

  /// Returns `true` when the address must be confirmed before signing in.
  Future<bool> signUp({required String email, required String password});

  Future<void> sendPasswordReset(String email);

  Future<void> updatePassword(String password);

  /// Ends the session on this device, or on every device.
  Future<void> signOut({bool everywhere = false});

  /// Permanently deletes the account and all of its data.
  Future<void> deleteAccount();
}

/// [AuthRepository] for demo mode: there are no accounts.
class DemoAuthRepository implements AuthRepository {
  const DemoAuthRepository();

  static const AuthFailure _unavailable = AuthFailure(
    'Accounts are not available in demo mode.',
  );

  @override
  bool get isEnabled => false;

  @override
  AuthSession get current => const AuthSession();

  @override
  Stream<AuthSession> get changes => const Stream.empty();

  @override
  Future<void> signIn({required String email, required String password}) =>
      Future.error(_unavailable);

  @override
  Future<bool> signUp({required String email, required String password}) =>
      Future.error(_unavailable);

  @override
  Future<void> sendPasswordReset(String email) => Future.error(_unavailable);

  @override
  Future<void> updatePassword(String password) => Future.error(_unavailable);

  @override
  Future<void> signOut({bool everywhere = false}) => Future.error(_unavailable);

  @override
  Future<void> deleteAccount() => Future.error(_unavailable);
}
