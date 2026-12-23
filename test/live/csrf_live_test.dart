@Timeout(Duration(minutes: 5))
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/paperless_api.dart';

import 'live_server.dart';

void main() {
  test('explore', () async {
    await createUser('writer');
    final token = await createToken('writer');
    final dio = liveDio(token);
    for (final accept in [dio.options.headers['Accept'], 'text/html']) {
      for (final follow in [false, true]) {
        final asked = Dio(BaseOptions(baseUrl: '$liveUrl/', validateStatus: (_) => true,
          followRedirects: follow,
          headers: {...dio.options.headers, 'Accept': accept}));
        final r = await asked.get<Object?>('api/');
        print('CSRF $accept follow=$follow -> ${r.statusCode} ${r.realUri.path} ${r.headers.value('content-type')} '
            'cookies=${[for (final c in r.headers['set-cookie'] ?? <String>[]) c.split('=').first]}');
      }
    }
    final sent = <Object?>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
      sent.add(o.headers['X-CSRFToken']);
      h.next(o);
    }));
    final tag = await PaperlessApi(dio).createTag({'name': 'Written'});
    print('CSRF sent $sent, created ${tag.name}');
  }, skip: liveSkip);
}
