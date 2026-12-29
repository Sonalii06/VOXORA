import 'dart:async';

import 'package:voxora/core/services/auth_repository.dart';

/// In-memory accounts for sign-in tests.
class FakeAuth implements AuthRepository {
  FakeAuth({AuthUser? user}) : _session = AuthSession(user: user);

  static const AuthUser priya = AuthUser(id: 'u1', email: 'priya@example.com');

  AuthSession _session;
  String? failure;
  bool needsConfirmation = false;
  bool isDeleted = false;
  bool? signedOutEverywhere;
  final StreamController<AuthSession> _changes = StreamController.broadcast(
    sync: true,
  );

  void emit(AuthSession session) {
    _session = session;
    _changes.add(session);
  }

  void _check() {
    final message = failure;
    if (message != null) throw AuthFailure(message);
  }

  @override
  bool get isEnabled => true;

  @override
  AuthSession get current => _session;

  @override
  Stream<AuthSession> get changes => _changes.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    _check();
    emit(const AuthSession(user: priya));
  }

  @override
  Future<bool> signUp({required String email, required String password}) async {
    _check();
    if (!needsConfirmation) emit(const AuthSession(user: priya));
    return needsConfirmation;
  }

  @override
  Future<void> sendPasswordReset(String email) async => _check();

  @override
  Future<void> updatePassword(String password) async {
    _check();
    emit(AuthSession(user: _session.user));
  }

  @override
  Future<void> signOut({bool everywhere = false}) async {
    signedOutEverywhere = everywhere;
    emit(const AuthSession());
  }

  @override
  Future<void> deleteAccount() async {
    _check();
    isDeleted = true;
    emit(const AuthSession());
  }
}
