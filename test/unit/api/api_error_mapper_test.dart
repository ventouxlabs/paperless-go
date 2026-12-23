import 'dart:io';
import 'dart:ui' show Locale;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_error_mapper.dart';
import 'package:paperless_go/l10n/l10n.dart';

DioException _dio(
  DioExceptionType type, {
  int? status,
  String path = 'https://secret-server.example.com/api/documents/',
  String? apiVersion,
}) {
  final opts = RequestOptions(path: path);
  return DioException(
    requestOptions: opts,
    type: type,
    response: status == null
        ? null
        : Response(
            requestOptions: opts,
            statusCode: status,
            headers: Headers.fromMap({
              'x-api-version': [?apiVersion],
            }),
            data: {'detail': 'internal stack trace leak'},
          ),
  );
}

void main() {
  test(
    'French API errors keep server details private and preserve fallbacks',
    () {
      final fr = deviceStrings(const [Locale('fr', 'CA')]);
      expect(
        friendlyApiMessage(
          _dio(DioExceptionType.badResponse, status: 404),
          strings: fr,
        ),
        'Élément introuvable.',
      );
      expect(
        friendlyApiMessage(_dio(DioExceptionType.badCertificate), strings: fr),
        contains('certificat'),
      );
      expect(
        friendlyApiMessage(_dio(DioExceptionType.unknown), strings: fr),
        'Une erreur inattendue est survenue.',
      );
      expect(
        friendlyApiMessage(
          _dio(DioExceptionType.unknown),
          strings: fr,
          fallback: 'Indisponible',
        ),
        'Indisponible',
      );
    },
  );

  // A session saved against a server that is too old reaches the screens.
  // A token request normally gets a 406 without the version header.
  for (final (newest, en, fr) in [
    ('8', 'This server is too old', 'Ce serveur est trop ancien'),
    ('11', 'Update the app', 'Mettez l’application à jour'),
    (null, 'If your server is newer', 'Si votre serveur est déjà plus récent'),
  ]) {
    test('a refused API version (newest: $newest) is explained in both '
        'languages', () {
      final error = _dio(
        DioExceptionType.badResponse,
        status: 406,
        apiVersion: newest,
      );
      expect(
        friendlyApiMessage(error, strings: deviceStrings(const [Locale('en')])),
        contains(en),
      );
      expect(
        friendlyApiMessage(error, strings: deviceStrings(const [Locale('fr')])),
        contains(fr),
      );
    });
  }

  group('friendlyApiMessage', () {
    test('never leaks server URL, body, or DioException internals', () {
      for (final type in DioExceptionType.values) {
        final msg = friendlyApiMessage(
          _dio(type, status: type == DioExceptionType.badResponse ? 500 : null),
        );
        expect(
          msg.contains('example.com'),
          isFalse,
          reason: 'URL leaked for $type',
        );
        expect(msg.contains('/api/'), isFalse, reason: 'path leaked for $type');
        expect(msg.contains('DioException'), isFalse);
        expect(msg.contains('stack trace leak'), isFalse);
        expect(msg, isNotEmpty);
      }
    });

    test('maps connection failures to a friendly reason', () {
      expect(
        friendlyApiMessage(_dio(DioExceptionType.connectionError)),
        contains('reach the server'),
      );
      expect(
        friendlyApiMessage(_dio(DioExceptionType.receiveTimeout)),
        contains('too long'),
      );
    });

    test('maps auth status to a sign-in message', () {
      expect(
        friendlyApiMessage(_dio(DioExceptionType.badResponse, status: 401)),
        contains('session'),
      );
      expect(
        friendlyApiMessage(_dio(DioExceptionType.badResponse, status: 403)),
        contains('session'),
      );
    });

    test('maps 404 and 5xx', () {
      expect(
        friendlyApiMessage(_dio(DioExceptionType.badResponse, status: 404)),
        contains('found'),
      );
      expect(
        friendlyApiMessage(_dio(DioExceptionType.badResponse, status: 503)),
        contains('server'),
      );
    });

    test('falls back for non-Dio errors without leaking toString', () {
      final msg = friendlyApiMessage(
        StateError('internal state secret'),
        fallback: 'Failed to load.',
      );
      expect(msg, 'Failed to load.');
      expect(msg.contains('secret'), isFalse);
    });

    test('uses the provided fallback for unknown type', () {
      expect(
        friendlyApiMessage(_dio(DioExceptionType.unknown), fallback: 'Custom.'),
        'Custom.',
      );
    });

    test('a real handshake failure (wrapped by dio as type: unknown) maps to '
        'the untrusted-certificate message', () {
      final opts = RequestOptions(path: 'https://secret-server.example.com/');
      final err = DioException(
        requestOptions: opts,
        type: DioExceptionType.unknown,
        error: const HandshakeException(
          'Handshake error in client',
          OSError(
            'CERTIFICATE_VERIFY_FAILED: unable to get local issuer '
            'certificate(handshake.cc:393)',
            0,
          ),
        ),
      );
      expect(friendlyApiMessage(err), kUntrustedCertificateMessage);
    });

    test('a non-certificate handshake failure gets its own message, not the '
        'CA message or the generic fallback', () {
      final opts = RequestOptions(path: 'https://secret-server.example.com/');
      final err = DioException(
        requestOptions: opts,
        type: DioExceptionType.unknown,
        error: const HandshakeException(
          'Handshake error in client',
          OSError('WRONG_VERSION_NUMBER(handshake.cc:393)', 0),
        ),
      );
      final msg = friendlyApiMessage(err, fallback: 'Custom fallback.');
      expect(msg, isNot(kUntrustedCertificateMessage));
      expect(msg, isNot('Custom fallback.'));
    });
  });

  group('isUntrustedCertificateError', () {
    test(
      'true for DioExceptionType.badCertificate regardless of the error',
      () {
        final opts = RequestOptions(path: 'https://x.example.com/');
        expect(
          isUntrustedCertificateError(
            DioException(
              requestOptions: opts,
              type: DioExceptionType.badCertificate,
            ),
          ),
          isTrue,
        );
      },
    );

    test('false for a plain unknown DioException with no error', () {
      final opts = RequestOptions(path: 'https://x.example.com/');
      expect(
        isUntrustedCertificateError(
          DioException(requestOptions: opts, type: DioExceptionType.unknown),
        ),
        isFalse,
      );
    });
  });
}
