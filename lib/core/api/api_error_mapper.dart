import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../l10n/l10n.dart';
import '../constants.dart';

/// Shown for any TLS failure caused by an untrusted certificate — both the
/// `badCertificate` type dio sets itself and a raw [HandshakeException] (see
/// [isUntrustedCertificateError]). Mentions restarting the app because
/// thumbnails use a process-lifetime `HttpClient` that a later refresh of
/// the trust store can't reach — only a fresh app start rebuilds it.
String get kUntrustedCertificateMessage => deviceStrings().apiCertificate;

/// Whether [error] is a TLS handshake failure caused by an untrusted
/// certificate.
///
/// dio 5.9.1's `IOHttpClientAdapter` only produces
/// [DioExceptionType.badCertificate] from its `validateCertificate` hook. A
/// real CERTIFICATE_VERIFY_FAILED from the underlying socket instead arrives
/// as a [HandshakeException] (a [TlsException], not a [SocketException]),
/// which escapes the adapter's `on SocketException` and gets wrapped by
/// `assureDioException` as `type: unknown` with no message.
bool isUntrustedCertificateError(DioException error) {
  if (error.type == DioExceptionType.badCertificate) return true;
  final cause = error.error;
  if (cause is! HandshakeException) return false;
  final detail = cause.osError?.message ?? cause.message;
  return detail.contains('CERTIFICATE_VERIFY_FAILED');
}

/// Which side is behind when Paperless-ngx refuses the API version the app
/// asks for (`ApiConstants.apiVersion`).
enum ApiVersionMismatch {
  serverTooOld,
  appTooOld,
  unknown;

  String message(AppLocalizations l10n) => switch (this) {
    serverTooOld => l10n.apiServerTooOld,
    appTooOld => l10n.apiAppTooOld,
    unknown => l10n.apiVersionMismatch,
  };
}

/// Reads [response] as a refused API version, or null when it is not one.
///
/// The `detail` object is what Django REST framework sends. A bare 406 can
/// also come from a proxy or firewall, where updating would not help. The
/// text is not compared because the server can translate it.
///
/// `X-Api-Version` is the newest version the server accepts. Paperless-ngx
/// only adds it for a user its middleware already knows (a session or a
/// remote-user header). The version is checked before a token is, so a 406 to
/// a token request normally has no such header and the answer is
/// [ApiVersionMismatch.unknown].
ApiVersionMismatch? apiVersionMismatch(Response<dynamic>? response) {
  if (response?.statusCode != 406) return null;
  final data = response?.data;
  if (data is! Map || data['detail'] is! String) return null;
  final newest = int.tryParse(
    response?.headers['x-api-version']?.firstOrNull ?? '',
  );
  final wanted = int.parse(ApiConstants.apiVersion);
  if (newest == null || newest == wanted) return ApiVersionMismatch.unknown;
  return newest < wanted
      ? ApiVersionMismatch.serverTooOld
      : ApiVersionMismatch.appTooOld;
}

/// Maps an error (typically a [DioException]) to a short, user-friendly message.
///
/// Never exposes internals: no server URL, no request/response body, no stack
/// trace, no raw `DioException.toString()`. Screens must interpolate the RESULT
/// of this function, never the raw error object:
///
/// ```dart
/// // SnackBar that keeps an action prefix:
/// Text('Failed to share: ${friendlyApiMessage(e)}')
/// // Full-screen error where the screen implies the action:
/// Text(friendlyApiMessage(err, fallback: 'Failed to load documents.'))
/// ```
String friendlyApiMessage(
  Object? error, {
  String? fallback,
  AppLocalizations? strings,
}) {
  final l10n = strings ?? deviceStrings();
  fallback ??= l10n.apiUnexpected;
  // Debug-only breadcrumb: keep the real error visible to developers without
  // ever leaking it into the release UI. assert(...) is stripped in release.
  assert(() {
    if (error != null) debugPrint('API error: $error');
    return true;
  }());
  if (error is DioException) {
    final mismatch = apiVersionMismatch(error.response);
    if (mismatch != null) return mismatch.message(l10n);
    if (isUntrustedCertificateError(error)) return l10n.apiCertificate;
    // A HandshakeException that isn't a trust failure (e.g. the port speaks
    // plain HTTP and returns WRONG_VERSION_NUMBER) still needs its own
    // message — it also arrives as type: unknown with no message.
    if (error.error is HandshakeException) {
      return l10n.apiSecureConnection;
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return l10n.apiTimeout;
      case DioExceptionType.connectionError:
        return l10n.apiUnreachable;
      case DioExceptionType.badCertificate:
        return l10n.apiCertificate;
      case DioExceptionType.cancel:
        // Callers that cancel intentionally (navigation, a superseded request)
        // should not render this — it's only meaningful for an unexpected cancel.
        return l10n.apiCancelled;
      case DioExceptionType.badResponse:
        return _messageForStatus(error.response?.statusCode, fallback, l10n);
      case DioExceptionType.unknown:
        return fallback;
    }
  }
  return fallback;
}

String _messageForStatus(int? status, String fallback, AppLocalizations l10n) {
  if (status == null) return fallback;
  if (status == 400 || status == 422) {
    return l10n.apiRejected;
  }
  if (status == 401 || status == 403) {
    return l10n.apiExpired;
  }
  if (status == 404) return l10n.apiMissing;
  if (status == 409) {
    return l10n.apiConflict;
  }
  if (status == 413) return l10n.apiTooLarge;
  if (status == 429) {
    return l10n.apiRateLimit;
  }
  if (status >= 500 && status < 600) {
    return l10n.apiServer;
  }
  return fallback;
}
