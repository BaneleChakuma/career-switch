import 'package:google_sign_in/google_sign_in.dart';

import '../domain/auth_failure.dart';

/// Asks the person to pick a Google account and returns its ID token,
/// which Supabase checks (#22). Returns null when they cancel, which is
/// not an error: they stay where they were.
abstract interface class GoogleAccountPicker {
  Future<String?> pickIdToken();
}

/// Android's own account sheet (Credential Manager), through
/// `google_sign_in`. [webClientId] is the *web* OAuth client from Google
/// Cloud: the token is issued for it, and Supabase checks that it was.
class NativeGoogleAccountPicker implements GoogleAccountPicker {
  NativeGoogleAccountPicker(this.webClientId);

  final String webClientId;
  Future<void>? _initialized;

  @override
  Future<String?> pickIdToken() async {
    final signIn = GoogleSignIn.instance;
    await (_initialized ??= signIn.initialize(serverClientId: webClientId));
    try {
      final account = await signIn.authenticate();
      final token = account.authentication.idToken;
      if (token == null) {
        throw const AuthFailureException(AuthFailure.googleFailed);
      }
      return token;
    } on GoogleSignInException catch (error) {
      // Some setup mistakes (a missing SHA-1, say) also come back as
      // "canceled"; see docs/auth.md if the sheet closes by itself.
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      throw const AuthFailureException(AuthFailure.googleFailed);
    }
  }
}
