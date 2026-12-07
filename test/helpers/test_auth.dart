import 'dart:async';

import 'package:career_switch/features/auth/data/auth_repository.dart';
import 'package:career_switch/features/auth/domain/account.dart';
import 'package:career_switch/features/auth/domain/auth_failure.dart';

/// An in-memory [AuthRepository] that behaves like Supabase Auth with
/// email confirmation on: sign-up sends a code, and nobody is signed in
/// until the code is verified.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({String? signedInAs}) : _email = signedInAs;

  /// The code every "email" contains.
  static const String code = '123456';

  final StreamController<String?> _changes =
      StreamController<String?>.broadcast();
  final Map<String, String> _passwords = {};
  final Set<String> _confirmed = {};
  final Map<String, Map<String, String>> _names = {};
  String? _email;

  /// Every call, in order, such as `signUp you@example.com`.
  final List<String> calls = [];

  /// Metadata sent with the last sign-up.
  Map<String, String>? lastSignUpNames;

  /// When set, the next call throws this and then it's cleared.
  AuthFailure? failNext;

  /// Adds a confirmed account, as if it had signed up earlier.
  void addAccount(String email, String password, {bool confirmed = true}) {
    _passwords[email] = password;
    if (confirmed) _confirmed.add(email);
  }

  @override
  String? get currentEmail => _email;

  @override
  Account? get currentAccount {
    final email = _email;
    if (email == null) return null;
    return Account.fromMetadata(
      email: email,
      provider: 'email',
      metadata: _names[email],
    );
  }

  /// Gives [email] a name, as if it had signed up with one.
  void nameAccount(String email, String first, String last) =>
      _names[email] = {'first_name': first, 'last_name': last};

  @override
  Stream<String?> get emailChanges => _changes.stream;

  void _signInAs(String? email) {
    _email = email;
    _changes.add(email);
  }

  void _maybeFail() {
    final failure = failNext;
    if (failure != null) {
      failNext = null;
      throw AuthFailureException(failure);
    }
  }

  @override
  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    calls.add('signUp $email');
    _maybeFail();
    if (_confirmed.contains(email)) {
      throw const AuthFailureException(AuthFailure.emailInUse);
    }
    lastSignUpNames = {'first_name': firstName, 'last_name': lastName};
    _names[email] = lastSignUpNames!;
    _passwords[email] = password;
  }

  @override
  Future<void> verifySignUpCode({
    required String email,
    required String code,
  }) async {
    calls.add('verify $email $code');
    _maybeFail();
    if (code != FakeAuthRepository.code || !_passwords.containsKey(email)) {
      throw const AuthFailureException(AuthFailure.codeWrongOrExpired);
    }
    _confirmed.add(email);
    _signInAs(email);
  }

  @override
  Future<void> resendSignUpCode({required String email}) async {
    calls.add('resend $email');
    _maybeFail();
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    calls.add('signIn $email');
    _maybeFail();
    if (_passwords[email] != password) {
      throw const AuthFailureException(AuthFailure.wrongEmailOrPassword);
    }
    if (!_confirmed.contains(email)) {
      throw const AuthFailureException(AuthFailure.emailNotConfirmed);
    }
    _signInAs(email);
  }

  /// Whether the Google button shows (#22).
  bool googleEnabled = true;

  /// The Google account the next pick returns; null means they cancel.
  String? nextGoogleEmail;

  @override
  bool get canSignInWithGoogle => googleEnabled;

  @override
  Future<bool> signInWithGoogle() async {
    calls.add('google');
    _maybeFail();
    final email = nextGoogleEmail;
    if (email == null) return false;
    // Google emails are already verified, so Supabase confirms them.
    _confirmed.add(email);
    _signInAs(email);
    return true;
  }

  @override
  Future<void> sendPasswordResetCode({required String email}) async {
    calls.add('sendReset $email');
    _maybeFail();
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    calls.add('reset $email');
    _maybeFail();
    if (code != FakeAuthRepository.code || !_passwords.containsKey(email)) {
      throw const AuthFailureException(AuthFailure.codeWrongOrExpired);
    }
    if (_passwords[email] == newPassword) {
      throw const AuthFailureException(AuthFailure.samePassword);
    }
    _passwords[email] = newPassword;
    _confirmed.add(email);
    _signInAs(email);
  }

  /// The password [email] has now, to check a reset.
  String? passwordOf(String email) => _passwords[email];

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _signInAs(null);
  }

  /// The saved session ran out, as when a refresh token is revoked.
  void expireSession() => _signInAs(null);

  Future<void> dispose() => _changes.close();
}
