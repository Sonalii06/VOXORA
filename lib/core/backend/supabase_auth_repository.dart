import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../services/auth_repository.dart';
import 'backend_config.dart';
import 'voxora_api.dart';

/// [AuthRepository] using Supabase email and password accounts.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth, this._api);

  final GoTrueClient _auth;
  final VoxoraApi _api;
  bool _isRecovering = false;

  static String get _redirectUrl =>
      kIsWeb ? Uri.base.origin : BackendConfig.mobileRedirectUrl;

  @override
  bool get isEnabled => true;

  @override
  AuthSession get current {
    final user = _auth.currentUser;
    return AuthSession(
      user: user == null
          ? null
          : AuthUser(id: user.id, email: user.email ?? ''),
      isRecoveringPassword: user != null && _isRecovering,
    );
  }

  @override
  Stream<AuthSession> get changes => _auth.onAuthStateChange
      // An expired link or refresh failure must not end the stream.
      .handleError((Object error) => debugPrint('Auth event error: $error'))
      .map((state) {
        if (state.event == AuthChangeEvent.passwordRecovery) {
          _isRecovering = true;
        } else if (state.event == AuthChangeEvent.signedOut) {
          _isRecovering = false;
        }
        return current;
      });

  static Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on AuthFailure {
      rethrow;
    } on AuthRetryableFetchException {
      throw const AuthFailure(
        'Could not reach VOXORA. Check your connection and try again.',
      );
    } on AuthException catch (error) {
      throw AuthFailure(messageFor(error.code));
    } on ApiFailure catch (failure) {
      throw AuthFailure(failure.message);
    } catch (_) {
      throw const AuthFailure('Something went wrong. Try again.');
    }
  }

  @visibleForTesting
  static String messageFor(String? code) => switch (code) {
    'invalid_credentials' => 'That email and password do not match.',
    'email_not_confirmed' =>
      'Confirm your email first. Check your inbox for the link.',
    'user_already_exists' ||
    'email_exists' => 'An account with that email already exists. Log in.',
    'weak_password' => 'Choose a stronger password.',
    'same_password' => 'Choose a password you have not used before.',
    'over_email_send_rate_limit' =>
      'VOXORA has sent all the emails it can for now. Try again in an hour.',
    'over_request_rate_limit' =>
      'Too many attempts. Wait a few minutes and try again.',
    'email_address_invalid' => 'Enter a valid email address.',
    'signup_disabled' => 'New accounts are closed right now.',
    _ => 'Something went wrong. Try again.',
  };

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _auth.signInWithPassword(email: email, password: password));

  @override
  Future<bool> signUp({required String email, required String password}) =>
      _guard(() async {
        final response = await _auth.signUp(
          email: email,
          password: password,
          emailRedirectTo: _redirectUrl,
          // The form cannot be sent without agreeing to the terms.
          data: {'terms_accepted_at': DateTime.now().toUtc().toIso8601String()},
        );
        return response.session == null;
      });

  @override
  Future<void> sendPasswordReset(String email) => _guard(
    () => _auth.resetPasswordForEmail(email, redirectTo: _redirectUrl),
  );

  @override
  Future<void> updatePassword(String password) => _guard(() async {
    await _auth.updateUser(UserAttributes(password: password));
    _isRecovering = false;
  });

  @override
  Future<void> signOut({bool everywhere = false}) => _guard(
    // The local scope works offline and leaves other devices signed in.
    () => _auth.signOut(
      scope: everywhere ? SignOutScope.global : SignOutScope.local,
    ),
  );

  @override
  Future<void> deleteAccount() => _guard(() async {
    await _api.call('delete_account', {'confirm': 'DELETE'});
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } on AuthException catch (error) {
      // The account is already gone; the local session is cleared regardless.
      debugPrint('Sign-out after deletion: $error');
    }
  });
}
