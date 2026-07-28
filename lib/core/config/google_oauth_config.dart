import 'package:flutter/foundation.dart';

class GoogleOAuthConfig {
  const GoogleOAuthConfig({
    required this.serverClientId,
    required this.iosClientId,
    required this.iosReversedClientId,
  });

  static const fromEnvironment = GoogleOAuthConfig(
    serverClientId: String.fromEnvironment('KARDO_GOOGLE_SERVER_CLIENT_ID'),
    iosClientId: String.fromEnvironment('KARDO_GOOGLE_IOS_CLIENT_ID'),
    iosReversedClientId: String.fromEnvironment(
      'KARDO_GOOGLE_IOS_REVERSED_CLIENT_ID',
    ),
  );

  final String serverClientId;
  final String iosClientId;
  final String iosReversedClientId;

  bool get hasServerClientId => serverClientId.trim().isNotEmpty;
  bool get hasIosClientId => iosClientId.trim().isNotEmpty;
  bool get hasIosReversedClientId => iosReversedClientId.trim().isNotEmpty;

  bool get isConfiguredForCurrentPlatform {
    if (kIsWeb) {
      return false;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return hasServerClientId && hasIosClientId && hasIosReversedClientId;
      case TargetPlatform.android:
        return hasServerClientId;
      default:
        return false;
    }
  }
}
