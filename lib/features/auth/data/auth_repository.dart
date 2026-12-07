import 'dart:async';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/account.dart';
import '../domain/auth_failure.dart';
import 'google_account_picker.dart';
import '../domain/auth_validation.dart';

/// The account calls the app makes, behind an interface so widget tests
/// use a fake instead of the network (the same idea as `BackendClient`
/// in the Sprint 1 brief).
///
/// Every method throws [AuthFailureException] when it fails, never a
/// Supabase type, so screens only deal with [AuthFailure].
abstract interface class AuthRepository {
  /// The signed-in person's email, or null when nobody is signed in.
  String? get currentEmail;

  /// The signed-in person's name, email and sign-in method (#119), or
  /// null when nobody is signed in.
  Account? get currentAccount;

  /// Fires with the new email (or null) whenever someone signs in or out,
  /// including when a saved session expires.
  Stream<String?> get emailChanges;

  /// Creates an account. Supabase emails a 6-digit code; nobody is signed
  /// in until [verifySignUpCode] succeeds.
  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  });

  /// Confirms the email with the [code] from it, and signs in.
  Future<void> verifySignUpCode({required String email, required String code});

  /// Sends a new sign-up code to [email].
  Future<void> resendSignUpCode({required String email});

  Future<void> signIn({required String email, required String password});

  /// Whether this build can offer "Continue with Google" (#22).
  bool get canSignInWithGoogle;

  /// Shows Google's account picker and signs in with the account picked.
  /// Returns false, changing nothing, if the person cancels.
  Future<bool> signInWithGoogle();

  /// Emails a 6-digit code for choosing a new password (#118). Succeeds
  /// whether or not [email] has an account, so nobody can use it to find
  /// out which emails are registered.
  Future<void> sendPasswordResetCode({required String email});

  /// Checks the reset [code], which signs in, then sets [newPassword].
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  /// Signs out on this phone. Works offline.
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth, {GoogleAccountPicker? google})
      : _google = google;

  final GoTrueClient _auth;

  /// Null when this build has no Google client ID, or runs on the web
  /// (which signs in with Google through a redirect instead; Sprint 14).
  final GoogleAccountPicker? _google;

  @override
  String? get currentEmail => _auth.currentUser?.email;

  @override
  Account? get currentAccount {
    final user = _auth.currentUser;
    if (user == null) return null;
    final provider = user.appMetadata['provider'];
    return Account.fromMetadata(
      email: user.email ?? '',
      provider: provider is String ? provider : null,
      providers: switch (user.appMetadata['providers']) {
        final List<dynamic> list => list.whereType<String>().toList(),
        _ => null,
      },
      metadata: user.userMetadata,
    );
  }

  @override
  Stream<String?> get emailChanges => _auth.onAuthStateChange
      .map((state) => state.session?.user.email)
      // A refresh that fails offline arrives as a stream error. The
      // session is still on the phone, so it isn't a sign-out: drop it.
      .handleError((Object _) {});

  @override
  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) =>
      _guard(() async {
        final response = await _auth.signUp(
          email: normaliseEmail(email),
          password: password,
          // Kept in the user's metadata until the profile table arrives
          // with #23.
          data: {'first_name': firstName.trim(), 'last_name': lastName.trim()},
        );
        // With email confirmation on, signing up with an email that already
        // has a confirmed account returns a user with no identities instead
        // of an error, so nobody can probe which emails are registered.
        // Tell the person to log in instead: they own the inbox the code
        // would go to, so this leaks nothing to them that the email
        // wouldn't.
        if (response.user?.identities?.isEmpty ?? false) {
          throw const AuthFailureException(AuthFailure.emailInUse);
        }
      });

  @override
  Future<void> verifySignUpCode({
    required String email,
    required String code,
  }) =>
      _guard(
        () => _auth.verifyOTP(
          email: normaliseEmail(email),
          token: code.trim(),
          type: OtpType.signup,
        ),
      );

  @override
  Future<void> resendSignUpCode({required String email}) => _guard(
        () => _auth.resend(email: normaliseEmail(email), type: OtpType.signup),
      );

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () => _auth.signInWithPassword(
          email: normaliseEmail(email),
          password: password,
        ),
      );

  @override
  bool get canSignInWithGoogle => _google != null;

  @override
  Future<bool> signInWithGoogle() async {
    final google = _google;
    if (google == null) {
      throw const AuthFailureException(AuthFailure.googleFailed);
    }
    final idToken = await google.pickIdToken();
    if (idToken == null) return false;
    // Supabase checks the token was issued for our web client ID (set in
    // the dashboard's Google provider), then signs in, creating the
    // account the first time.
    await _guard(
      () => _auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      ),
    );
    return true;
  }

  @override
  Future<void> sendPasswordResetCode({required String email}) =>
      _guard(() => _auth.resetPasswordForEmail(normaliseEmail(email)));

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _guard(() async {
        final normalised = normaliseEmail(email);
        // The code signs in and can only be used once. If saving the
        // password failed last time (offline, say), this email is already
        // signed in, so a retry goes straight to saving it.
        if (_auth.currentUser?.email != normalised) {
          await _auth.verifyOTP(
            email: normalised,
            token: code.trim(),
            type: OtpType.recovery,
          );
        }
        await _auth.updateUser(UserAttributes(password: newPassword));
      });

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on Object {
      // The session is already gone from the phone; only telling the
      // server failed (offline, say). That's still a sign-out here.
    }
  }

  /// Runs [call] and turns any failure into an [AuthFailureException].
  Future<void> _guard(Future<void> Function() call) async {
    try {
      await call();
    } on AuthFailureException {
      rethrow;
    } on AuthRetryableFetchException catch (error) {
      throw AuthFailureException(AuthFailure.forRetryable(error.statusCode));
    } on AuthException catch (error) {
      throw AuthFailureException(_failureFor(error));
    } on ClientException {
      // No dart:io here, so this file still builds for the web app.
      throw const AuthFailureException(AuthFailure.offline);
    } on TimeoutException {
      throw const AuthFailureException(AuthFailure.offline);
    }
  }

  static AuthFailure _failureFor(AuthException error) {
    final failure = AuthFailure.fromCode(error.code);
    // A wrong or expired code comes back as 403 "otp_expired" from newer
    // servers, but some versions send a bare 401/403 with no code.
    if (failure == AuthFailure.unknown &&
        (error.statusCode == '401' || error.statusCode == '403') &&
        error.message.toLowerCase().contains('token')) {
      return AuthFailure.codeWrongOrExpired;
    }
    return failure;
  }
}

/// Used when the app is built without a backend, as in widget tests that
/// aren't about accounts. Nobody is ever signed in, and every call fails
/// politely instead of crashing. `main()` passes [SupabaseAuthRepository].
class NoAuthRepository implements AuthRepository {
  const NoAuthRepository();

  static const _unavailable = AuthFailureException(AuthFailure.unknown);

  @override
  String? get currentEmail => null;

  @override
  Account? get currentAccount => null;

  @override
  Stream<String?> get emailChanges => const Stream.empty();

  @override
  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async =>
      throw _unavailable;

  @override
  Future<void> verifySignUpCode({
    required String email,
    required String code,
  }) async =>
      throw _unavailable;

  @override
  Future<void> resendSignUpCode({required String email}) async =>
      throw _unavailable;

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async =>
      throw _unavailable;

  @override
  bool get canSignInWithGoogle => false;

  @override
  Future<bool> signInWithGoogle() async => throw _unavailable;

  @override
  Future<void> sendPasswordResetCode({required String email}) async =>
      throw _unavailable;

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async =>
      throw _unavailable;

  @override
  Future<void> signOut() async {}
}
