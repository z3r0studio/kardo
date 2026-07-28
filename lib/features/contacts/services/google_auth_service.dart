import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/google_oauth_config.dart';

class GoogleAuthNotConfiguredException implements Exception {
  const GoogleAuthNotConfiguredException();

  @override
  String toString() => 'Google setup is not ready yet.';
}

class GoogleAuthorizationException implements Exception {
  const GoogleAuthorizationException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class GoogleAuthService {
  Future<Map<String, String>> authorizationHeaders(List<String> scopes);
  Future<void> disconnect();
}

class GoogleSignInAuthService implements GoogleAuthService {
  GoogleSignInAuthService(this._config);

  final GoogleOAuthConfig _config;

  bool _initialized = false;
  GoogleSignInAccount? _currentUser;

  @override
  Future<Map<String, String>> authorizationHeaders(List<String> scopes) async {
    await _ensureInitialized();

    final user = await _ensureUser(scopeHint: scopes);
    final cachedHeaders = await user.authorizationClient.authorizationHeaders(
      scopes,
    );
    if (cachedHeaders != null) {
      return cachedHeaders;
    }

    try {
      await user.authorizationClient.authorizeScopes(scopes);
      final grantedHeaders = await user.authorizationClient
          .authorizationHeaders(scopes);
      if (grantedHeaders == null) {
        throw const GoogleAuthorizationException(
          'Google sign-in finished, but Kardo could not use it yet. Please try again.',
        );
      }

      return grantedHeaders;
    } on GoogleSignInException catch (error) {
      throw GoogleAuthorizationException(_describeGoogleError(error));
    }
  }

  @override
  Future<void> disconnect() async {
    await _ensureInitialized();
    _currentUser = null;
    await GoogleSignIn.instance.disconnect();
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) {
      return;
    }

    if (!_config.isConfiguredForCurrentPlatform) {
      throw const GoogleAuthNotConfiguredException();
    }

    await GoogleSignIn.instance.initialize(
      clientId: _config.hasIosClientId ? _config.iosClientId : null,
      serverClientId: _config.hasServerClientId ? _config.serverClientId : null,
    );
    _initialized = true;
  }

  Future<GoogleSignInAccount> _ensureUser({
    List<String> scopeHint = const <String>[],
  }) async {
    if (_currentUser != null) {
      return _currentUser!;
    }

    final lightweightAttempt =
        await (GoogleSignIn.instance.attemptLightweightAuthentication() ??
            Future<GoogleSignInAccount?>.value());
    if (lightweightAttempt != null) {
      _currentUser = lightweightAttempt;
      return lightweightAttempt;
    }

    try {
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: scopeHint,
      );
      _currentUser = account;
      return account;
    } on GoogleSignInException catch (error) {
      throw GoogleAuthorizationException(_describeGoogleError(error));
    }
  }

  String _describeGoogleError(GoogleSignInException error) {
    switch (error.code) {
      case GoogleSignInExceptionCode.canceled:
        return 'Google sign-in was canceled.';
      case GoogleSignInExceptionCode.interrupted:
        return 'Google sign-in was interrupted. Try again.';
      case GoogleSignInExceptionCode.clientConfigurationError:
        return 'This build is missing part of the Google setup.';
      case GoogleSignInExceptionCode.providerConfigurationError:
        return 'Google sign-in is not available in this build yet.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return 'Google sign-in is not available right now. Reopen the app and try again.';
      case GoogleSignInExceptionCode.userMismatch:
        return 'This Google account does not match the one used earlier. Reconnect Google and try again.';
      case GoogleSignInExceptionCode.unknownError:
        return 'Google sign-in did not finish. Try again.';
    }
  }
}
