import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/auth_repository.dart';
import '../domain/account.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_validation.dart';

/// Who is signed in, and the steps to sign up, verify and log in.
///
/// The router listens to it to keep signed-in people away from the
/// log-in and sign-up screens. Screens call its methods and show the
/// [AuthFailure] message when one throws [AuthFailureException].
class AuthSession extends ChangeNotifier {
  /// [clearLocalData] removes personal data saved on the phone (the
  /// unfinished quiz, the region). It runs after a deliberate [signOut].
  AuthSession(this._repository, {Future<void> Function()? clearLocalData})
      : _clearLocalData = clearLocalData,
        _email = _repository.currentEmail {
    _subscription = _repository.emailChanges.listen(_setEmail);
  }

  final AuthRepository _repository;
  final Future<void> Function()? _clearLocalData;
  late final StreamSubscription<String?> _subscription;
  String? _email;
  String? _pendingEmail;
  String? _pendingResetEmail;
  bool _disposed = false;

  bool get isSignedIn => _email != null;

  /// The signed-in person's email.
  String? get email => _email;

  /// Name, email and sign-in method for Profile, or null when signed out.
  Account? get account => isSignedIn ? _repository.currentAccount : null;

  /// The email waiting for its verification code, kept here rather than in
  /// the URL so it never shows up in web history or analytics page views.
  String? get pendingEmail => _pendingEmail;

  /// The email a password-reset code was sent to (#118). Like
  /// [pendingEmail], kept in memory and never in the URL.
  String? get pendingResetEmail => _pendingResetEmail;

  void _setEmail(String? email) {
    if (email == _email || _disposed) return;
    _email = email;
    notifyListeners();
  }

  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final normalised = normaliseEmail(email);
    await _repository.signUp(
      firstName: firstName,
      lastName: lastName,
      email: normalised,
      password: password,
    );
    _pendingEmail = normalised;
    notifyListeners();
  }

  /// Checks [code] against [pendingEmail] and signs in.
  Future<void> verifyCode(String code) async {
    final email = _pendingEmail;
    if (email == null) {
      throw const AuthFailureException(AuthFailure.codeWrongOrExpired);
    }
    await _repository.verifySignUpCode(email: email, code: code);
    _pendingEmail = null;
    // Read it now rather than waiting for the stream, so the router sees
    // the sign-in before the screen navigates.
    _setEmail(_repository.currentEmail);
  }

  Future<void> resendCode() async {
    final email = _pendingEmail;
    if (email == null) return;
    await _repository.resendSignUpCode(email: email);
  }

  Future<void> signIn({required String email, required String password}) async {
    final normalised = normaliseEmail(email);
    try {
      await _repository.signIn(email: normalised, password: password);
    } on AuthFailureException catch (error) {
      // Signed up but never entered the code: the Verify screen picks
      // this email up.
      if (error.failure == AuthFailure.emailNotConfirmed) {
        _pendingEmail = normalised;
      }
      rethrow;
    }
    _setEmail(_repository.currentEmail);
  }

  bool get canSignInWithGoogle => _repository.canSignInWithGoogle;

  /// Signs in with a Google account (#22). False if they cancelled.
  Future<bool> signInWithGoogle() async {
    final signedIn = await _repository.signInWithGoogle();
    if (signedIn) _setEmail(_repository.currentEmail);
    return signedIn;
  }

  /// Emails a code for a new password (#118).
  Future<void> sendResetCode(String email) async {
    final normalised = normaliseEmail(email);
    await _repository.sendPasswordResetCode(email: normalised);
    _pendingResetEmail = normalised;
    notifyListeners();
  }

  Future<void> resendResetCode() async {
    final email = _pendingResetEmail;
    if (email == null) return;
    await _repository.sendPasswordResetCode(email: email);
  }

  /// Checks [code] for [pendingResetEmail], sets [newPassword] and signs
  /// in.
  Future<void> resetPassword({
    required String code,
    required String newPassword,
  }) async {
    final email = _pendingResetEmail;
    if (email == null) {
      throw const AuthFailureException(AuthFailure.codeWrongOrExpired);
    }
    await _repository.resetPassword(
      email: email,
      code: code,
      newPassword: newPassword,
    );
    _pendingResetEmail = null;
    _setEmail(_repository.currentEmail);
  }

  /// Signs out and clears personal data from the phone (#21). Only this
  /// clears it: a session that just expires keeps an unfinished quiz.
  Future<void> signOut() async {
    try {
      await _repository.signOut();
    } finally {
      _setEmail(null);
      await _clearLocalData?.call();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}

/// Makes the app's [AuthSession] available below it.
class AuthScope extends InheritedNotifier<AuthSession> {
  const AuthScope({
    super.key,
    required AuthSession session,
    required super.child,
  }) : super(notifier: session);

  static AuthSession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'No AuthScope above this widget');
    return scope!.notifier!;
  }

  /// For callbacks such as button presses: reads without rebuilding.
  static AuthSession read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'No AuthScope above this widget');
    return scope!.notifier!;
  }
}
