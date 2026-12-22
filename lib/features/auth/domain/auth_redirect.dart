import 'package:flutter/foundation.dart';

const nativeAuthCallback = 'io.supabase.mobileshop://login-callback/';

String googleOAuthRedirectUrl({Uri? browserUri}) {
  if (!kIsWeb && browserUri == null) return nativeAuthCallback;

  final current = browserUri ?? Uri.base;
  return Uri(
    scheme: current.scheme,
    host: current.host,
    port: current.hasPort ? current.port : null,
    path: current.path,
  ).toString();
}
