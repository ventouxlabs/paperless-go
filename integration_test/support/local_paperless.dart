import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:mime/mime.dart';

/// One multipart upload as it arrived over the socket.
class ReceivedUpload {
  ReceivedUpload(this.fields, this.filename, this.bytes);

  final Map<String, String> fields;
  final String? filename;
  final List<int> bytes;
}

/// The few Paperless-ngx endpoints the login and upload flows need, served
/// over real HTTPS from inside the test process.
class LocalPaperless {
  LocalPaperless._(this._server);

  static const token = 'device-test-token';
  static const documentTitle = 'Device test document';
  static const _taskId = '7c1f0a52-0c5e-4c0e-9d5e-0f6f8f1f9a10';

  final HttpServer _server;
  final uploads = <ReceivedUpload>[];

  /// Requests the server could not answer, checked at the end of each test.
  final errors = <Object>[];

  String get url => 'https://localhost:${_server.port}';

  static Future<LocalPaperless> start({
    required List<int> certificate,
    required List<int> privateKey,
  }) async {
    final server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      SecurityContext()
        ..useCertificateChainBytes(certificate)
        ..usePrivateKeyBytes(privateKey),
    );
    final paperless = LocalPaperless._(server);
    server.listen(paperless._answer);
    return paperless;
  }

  Future<void> close() => _server.close(force: true);

  Future<void> _answer(HttpRequest request) async {
    try {
      await _route(request);
    } on Exception catch (e) {
      errors.add('${request.method} ${request.uri.path}: $e');
    }
  }

  Future<void> _route(HttpRequest request) async {
    final path = request.uri.path;
    // The login screen probes the server before it has a token.
    if (path == '/api/') return _json(request, <String, Object>{});
    if (path.startsWith('/api/auth/headless/')) {
      return _json(request, {'detail': 'Not found.'}, status: 404);
    }
    if (request.headers.value('authorization') != 'Token $token') {
      return _json(request, {'detail': 'Invalid token.'}, status: 401);
    }
    if (request.method == 'POST' && path == '/api/documents/post_document/') {
      uploads.add(await _readUpload(request));
      return _json(request, _taskId);
    }
    if (request.method != 'GET') {
      errors.add('Unexpected ${request.method} $path');
      return _json(request, {'detail': 'Not found.'}, status: 404);
    }
    if (path.endsWith('/thumb/')) return _thumbnail(request);
    return _json(request, switch (path) {
      '/api/statistics/' => {'documents_total': 1, 'documents_inbox': 0},
      '/api/ui_settings/' => {
        'settings': <String, Object>{},
        'permissions': <String>[],
      },
      '/api/documents/' => _page([
        {
          'id': 1,
          'title': documentTitle,
          'tags': <int>[],
          'created': '2026-01-02',
          'modified': '2026-01-02T08:00:00Z',
          'added': '2026-01-02T08:00:00Z',
        },
      ]),
      '/api/tasks/' => [
        if (uploads.isNotEmpty &&
            request.uri.queryParameters['task_id'] == _taskId)
          {'task_id': _taskId, 'status': 'SUCCESS', 'related_document': '2'},
      ],
      _ => _page([]),
    });
  }

  static Map<String, Object?> _page(List<Object> results) => {
    'count': results.length,
    'next': null,
    'previous': null,
    'results': results,
  };

  static Future<void> _json(
    HttpRequest request,
    Object? body, {
    int status = 200,
  }) {
    final response = request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    return response.close();
  }

  static Future<void> _thumbnail(HttpRequest request) {
    final response = request.response
      ..headers.contentType = ContentType('image', 'png')
      ..add(img.encodePng(img.Image(width: 8, height: 8)));
    return response.close();
  }

  static Future<ReceivedUpload> _readUpload(HttpRequest request) async {
    final boundary = request.headers.contentType!.parameters['boundary']!;
    final fields = <String, String>{};
    String? filename;
    var bytes = <int>[];
    await for (final part in MimeMultipartTransformer(boundary).bind(request)) {
      final disposition = HeaderValue.parse(
        part.headers['content-disposition']!,
      );
      final content = await part.fold(
        <int>[],
        (all, chunk) => all..addAll(chunk),
      );
      final name = disposition.parameters['name']!;
      if (name == 'document') {
        filename = disposition.parameters['filename'];
        bytes = content;
      } else {
        fields[name] = utf8.decode(content);
      }
    }
    return ReceivedUpload(fields, filename, bytes);
  }
}
