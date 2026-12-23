// The app asks for API version 9, which Paperless-ngx accepts from 2.16. A
// server that does not accept it refuses every REST request with a 406, before
// it looks at the credentials.
//
// Loopback servers stand in for it, so the real Dio clients are exercised.

import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/l10n/l10n.dart';

const _tooOld =
    'This server is too old. Paperless Go needs Paperless-ngx 2.16 or newer.';
const _appTooOld =
    'This server no longer supports this version of Paperless Go. '
    'Update the app.';
const _unknown =
    'The server refused the API version this app uses. Paperless Go needs '
    'Paperless-ngx 2.16 or newer. If your server is newer, update the app.';

/// What Django REST framework answers for a version it does not allow.
const _drfBody = '{"detail":"Invalid version in \\"Accept\\" header."}';

typedef _Server = ({String url, List<HttpRequest> requests});

Future<_Server> _serve(void Function(HttpRequest request) answer) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  final requests = <HttpRequest>[];
  server.listen((request) async {
    requests.add(request);
    await request.drain<void>();
    answer(request);
    await request.response.close();
  });
  return (
    url: 'http://${server.address.host}:${server.port}',
    requests: requests,
  );
}

void _json(HttpRequest request, int status, String body) => request.response
  ..statusCode = status
  ..headers.contentType = ContentType.json
  ..write(body);

void _html(HttpRequest request, int status, String body) => request.response
  ..statusCode = status
  ..headers.contentType = ContentType.html
  ..write(body);

/// Checks the version before the credentials, as Django REST framework does.
/// `api/` leads to the API browser, as it does since 2.15.0. That page only
/// comes as HTML, so it refuses the app before it looks at the version.
/// [newest] is only sent to users the middleware already knows.
Future<_Server> _paperless(Set<int> allowed, {String? newest}) =>
    _serve((request) {
      switch (request.uri.path) {
        case '/api/':
          request.response
            ..statusCode = 302
            ..headers.set('location', 'schema/view/');
          return;
        case '/api/schema/view/':
          _html(request, 406, '406 Not Acceptable');
          return;
      }
      final accept = request.headers.value('accept')!;
      final version = int.parse(accept.split('version=').last);
      if (newest != null) {
        request.response.headers.set('X-Api-Version', newest);
      }
      if (allowed.contains(version)) {
        _json(request, 401, '{"detail":"Not authenticated"}');
      } else {
        _json(request, 406, _drfBody);
      }
    });

/// Paperless-ngx 2.15.
Future<_Server> _oldServer() => _paperless({1, 2, 3, 4, 5, 6, 7, 8});

Future<_Server> _redirectTo(String url) => _serve((request) {
  request.response
    ..statusCode = 302
    ..headers.set('location', '$url${request.uri}');
});

Matcher _authError(String message) => throwsA(
  isA<AuthException>().having((e) => e.message, 'message', message),
);

void main() {
  for (final (name, start, message) in [
    ('older than the app needs', _oldServer, _tooOld),
    ('that dropped the app\'s version', () => _paperless({10, 11}), _appTooOld),
    (
      'naming an older newest version',
      () => _paperless({}, newest: '8'),
      _tooOld,
    ),
    (
      'naming a newer newest version',
      () => _paperless({}, newest: '11'),
      _appTooOld,
    ),
    (
      'that does not say which side is behind',
      () => _serve((request) {
        if (request.headers.value('accept')!.endsWith('version=9')) {
          _json(request, 406, _drfBody);
        } else {
          _json(request, 500, '{}');
        }
      }),
      _unknown,
    ),
    (
      'behind a proxy that answers the second question with a page',
      () => _serve((request) {
        if (request.headers.value('accept')!.endsWith('version=9')) {
          _json(request, 406, _drfBody);
        } else {
          _html(request, 200, '<h1>Sign in</h1>');
        }
      }),
      _unknown,
    ),
  ]) {
    test('the connection test and sign-in explain a server $name', () async {
      final (:url, requests: _) = await start();

      expect(
        await AuthService().testConnection(url),
        (ok: false, reason: message),
      );
      await expectLater(
        AuthService().loginWithCredentials(url, 'user', 'password'),
        _authError(message),
      );
      await expectLater(
        AuthService().loginWithToken(url, 'token'),
        _authError(message),
      );
    });
  }

  test('the second question carries no credentials', () async {
    final server = await _oldServer();

    await expectLater(
      AuthService().loginWithToken(server.url, 'token'),
      _authError(_tooOld),
    );

    expect(server.requests, hasLength(2));
    expect(server.requests.first.headers.value('authorization'), isNotNull);
    expect(server.requests.last.headers.value('authorization'), isNull);
  });

  test('a 406 from a proxy or firewall is not blamed on the version', () async {
    final (:url, requests: _) = await _serve(
      (request) => _html(request, 406, '<h1>Not Acceptable</h1>'),
    );

    expect((await AuthService().testConnection(url)).ok, isTrue);
    await expectLater(
      AuthService().loginWithToken(url, 'token'),
      _authError('Server returned HTTP 406'),
    );
  });

  test('the connection test passes a server that accepts the version', () async {
    final (:url, requests: _) = await _paperless({9, 10});

    expect(await AuthService().testConnection(url), (ok: true, reason: null));
  });

  test('refused credentials are explained in the phone language', () async {
    final (:url, requests: _) = await _paperless({9, 10});
    final service = AuthService(
      strings: () => deviceStrings(const [Locale('fr', 'FR')]),
    );

    await expectLater(
      service.loginWithCredentials(url, 'user', 'password'),
      _authError('Nom d’utilisateur ou mot de passe incorrect'),
    );
    await expectLater(
      service.loginWithToken(url, 'token'),
      _authError('Jeton d’API incorrect ou expiré'),
    );
  });

  group('testConnection through a redirect', () {
    test('finds a server that is too old, without credentials', () async {
      final old = await _oldServer();
      final front = await _redirectTo(old.url);

      expect(
        await AuthService().testConnection(front.url),
        (ok: false, reason: _tooOld),
      );
      expect(old.requests, isNotEmpty);
      for (final request in [...front.requests, ...old.requests]) {
        expect(request.headers.value('authorization'), isNull);
        expect(request.headers.value('cookie'), isNull);
      }
    });

    test('passes a server that accepts the version', () async {
      final current = await _paperless({9, 10});
      final front = await _redirectTo(current.url);

      expect(
        await AuthService().testConnection(front.url),
        (ok: true, reason: null),
      );
    });

    test('passes a login page and a redirect loop, as before', () async {
      final page = await _serve(
        (request) => _html(request, 200, '<h1>Sign in</h1>'),
      );
      final front = await _redirectTo(page.url);
      expect((await AuthService().testConnection(front.url)).ok, isTrue);

      final loop = await _redirectTo('');
      expect((await AuthService().testConnection(loop.url)).ok, isTrue);
    });
  });
}
