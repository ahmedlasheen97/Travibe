import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/l10n/l10n.dart';

/// Native identity only. Laravel remains the application's session authority.
class GoogleAuthService {
  static const iosClientId =
      '260901900671-fg8qsqc60vaesd1p6m62pm0jemmddfih.apps.googleusercontent.com';
  static const webClientId =
      '260901900671-jp93den2ef4gp61m0l1clv646h1bc25l.apps.googleusercontent.com';
  static Future<void>? _initialization;

  /// Null means the user cancelled; it is not a failed Travibe login.
  Future<String?> signIn() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      throw ApiError(message: L10n.current.googleSignInCurrentlyAvailableOn);
    }
    final google = GoogleSignIn.instance;
    await (_initialization ??= google.initialize(
      clientId: iosClientId,
      serverClientId: webClientId,
    ));
    try {
      final account = await google.authenticate();
      final token = account.authentication.idToken;
      if (token == null || token.trim().isEmpty) {
        throw ApiError(message: L10n.current.googleDidNotReturnIdToken);
      }
      return token;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      // Native exception descriptions may contain credentials; do not log them.
      throw ApiError(message: L10n.current.unableSignInWithGoogleRetry);
    }
  }
}
