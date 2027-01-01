import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'auth_service.dart';

/// Menjalankan alur OAuth 2.0 Google untuk aplikasi Kayuh menggunakan
/// Web Client ID & backend MySQL (`server/index.js`).
class GoogleOAuthService {
  static const String clientId =
      '682451196065-t1ekire881ubg3k449g7lc0pnjd4eopp.apps.googleusercontent.com';
  static const String redirectUri =
      'http://localhost:3000/api/auth/google/callback';
  static const MethodChannel _oauthChannel =
      MethodChannel('com.kayuh.kayuh/oauth');

  static Future<AuthUser> signIn({required String baseUrl}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw Exception('Login Google saat ini hanya didukung di perangkat Android.');
    }

    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final isLocalLoopback = cleanBase.startsWith('http://localhost:3000') ||
        cleanBase.startsWith('http://127.0.0.1:3000');
    final activeRedirectUri = isLocalLoopback
        ? redirectUri
        : '$cleanBase/api/auth/google/callback';

    final state = _randomState();
    final authUri = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': clientId,
      'redirect_uri': activeRedirectUri,
      'response_type': 'code',
      'scope': 'openid email profile',
      'state': state,
      'access_type': 'offline',
      'prompt': 'select_account',
    });

    HttpServer? localServer;
    if (isLocalLoopback) {
      try {
        localServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 3000);
      } on SocketException {
        localServer = null;
      }
    }

    await _oauthChannel.invokeMethod<void>('launchUrl', {
      'url': authUri.toString(),
    });

    if (localServer != null) {
      try {
        final code = await _waitForLocalCallback(localServer, state);
        return await const AuthService().loginWithGoogleCode(
          baseUrl: baseUrl,
          code: code,
          redirectUri: activeRedirectUri,
        );
      } finally {
        await localServer.close(force: true);
      }
    }

    // Polling ke server backend (https://kayuah.paradiseofmath.com/api/auth/google/status).
    final deadline = DateTime.now().add(const Duration(minutes: 2));
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      final user = await const AuthService().pollGoogleStatus(
        baseUrl: baseUrl,
        state: state,
      );
      if (user != null) return user;
    }
    throw Exception('Waktu login Google habis. Silakan coba lagi.');
  }

  static Future<String> _waitForLocalCallback(
    HttpServer server,
    String expectedState,
  ) async {
    final completer = Completer<String>();
    final sub = server.listen((HttpRequest req) async {
      if (req.uri.path != '/api/auth/google/callback') {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
        return;
      }

      final error = req.uri.queryParameters['error'];
      final state = req.uri.queryParameters['state'];
      final code = req.uri.queryParameters['code'];

      final ok = error == null &&
          code != null &&
          code.isNotEmpty &&
          state == expectedState;

      req.response
        ..statusCode = ok ? HttpStatus.ok : HttpStatus.badRequest
        ..headers.contentType = ContentType.html
        ..write(_callbackHtml(ok));
      await req.response.close();

      if (!completer.isCompleted) {
        if (ok) {
          completer.complete(code);
        } else {
          completer.completeError(
            Exception(error ?? 'Login Google dibatalkan.'),
          );
        }
      }
    });

    try {
      return await completer.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () =>
            throw Exception('Waktu login Google habis. Silakan coba lagi.'),
      );
    } finally {
      await sub.cancel();
    }
  }

  static String _callbackHtml(bool ok) {
    final title = ok ? 'Berhasil masuk dengan Google!' : 'Login Google dibatalkan.';
    final color = ok ? '#D94F1E' : '#B3261E';
    return '<!doctype html><html><head><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width,initial-scale=1">'
        '<title>Kayuh</title></head>'
        '<body style="font-family:sans-serif;display:flex;align-items:center;'
        'justify-content:center;min-height:100vh;margin:0;background:#fff7f2;'
        'color:#171a17;text-align:center;padding:24px;">'
        '<div><h2 style="color:$color">$title</h2>'
        '<p>Kembali ke aplikasi Kayuh...</p>'
        '<a href="kayuh://oauth-done" style="display:inline-block;margin-top:12px;'
        'padding:12px 24px;background:#D94F1E;color:#fff;border-radius:999px;'
        'text-decoration:none;font-weight:bold;">Buka Kayuh</a></div>'
        '<script>setTimeout(function(){window.location.href="kayuh://oauth-done";},250);</script>'
        '</body></html>';
  }

  static String _randomState() {
    final rand = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }
}
