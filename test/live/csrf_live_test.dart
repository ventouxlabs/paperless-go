@Timeout(Duration(minutes: 5))
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/paperless_api.dart';

import 'live_server.dart';

/// The CSRF interceptor in lib/core/api/dio_client.dart asks `api/` for a
/// csrftoken cookie before the first write. These pin down what it gets.
void main() {
  group('CSRF', () {
    late Dio dio;

    setUpAll(() => createUser('writer'));
    setUp(() async => dio = liveDio(await createToken('writer')));

    /// Asks `api/` as the interceptor does, except for [accept].
    Future<({int? status, bool cookie})> ask({String? accept}) async {
      final plain = Dio(
        BaseOptions(
          baseUrl: dio.options.baseUrl,
          validateStatus: (_) => true,
          headers: {...dio.options.headers, 'Accept': ?accept},
        ),
      );
      addTearDown(plain.close);
      final response = await plain.get<Object?>('api/');
      return (
        status: response.statusCode,
        cookie: (response.headers['set-cookie'] ?? const []).any(
          (cookie) => cookie.startsWith('csrftoken='),
        ),
      );
    }

    // `api/` redirects to an HTML page, which refuses the app's JSON Accept.
    test('the request of the interceptor brings no cookie', () async {
      expect(await ask(), (status: 406, cookie: false));
      expect(await ask(accept: 'text/html'), (status: 200, cookie: true));
    });

    test('a write is accepted without the token', () async {
      final sent = <Object?>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent.add(options.headers['X-CSRFToken']);
            handler.next(options);
          },
        ),
      );
      final api = PaperlessApi(dio);
      final tag = await api.createTag({'name': 'Written'});
      await api.deleteTag(tag.id);
      expect(sent, [null, null]);
    });
  }, skip: liveSkip);
}
