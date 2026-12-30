// Shared harness for screen-flow widget tests.
//
// Screens run against the real providers, repositories and [PaperlessApi]; only
// the edges are faked: HTTP ([FakeServer]), the database (in memory), the
// session and the router's other destinations.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/cache_owner.dart';
import 'package:paperless_go/core/database/database_provider.dart';

import 'localized_app.dart';

/// A request as the server received it.
class SentRequest {
  SentRequest(this.method, this.path, this.query, this.data);

  final String method;
  final String path;
  final Map<String, dynamic> query;
  final Object? data;

  /// Multipart fields, keeping repeated names such as `tags`.
  List<String> field(String name) => [
    for (final e in (data! as FormData).fields)
      if (e.key == name) e.value,
  ];

  String? get uploadedFilename =>
      (data! as FormData).files.single.value.filename;
}

typedef Reply = FutureOr<ResponseBody> Function(SentRequest request);

ResponseBody jsonReply(Object? body, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

Map<String, dynamic> page(List<Object> results) => {
  'count': results.length,
  'next': null,
  'previous': null,
  'results': results,
};

Map<String, dynamic> named(int id, String name) => {
  'id': id,
  'name': name,
  'slug': name.toLowerCase(),
};

/// In-memory Paperless server. Replies are keyed by `'METHOD path'`; any
/// unlisted GET answers with an empty page.
class FakeServer implements HttpClientAdapter {
  FakeServer({this.url = 'https://paperless.test'});

  final String url;
  final requests = <SentRequest>[];
  final replies = <String, Reply>{};

  void on(String key, Object? body, {int status = 200}) =>
      replies[key] = (_) => jsonReply(body, status: status);

  List<SentRequest> sent(String method, String path) => [
    for (final r in requests)
      if (r.method == method && r.path == path) r,
  ];

  late final PaperlessApi api = PaperlessApi(
    Dio(BaseOptions(baseUrl: '$url/'))
      ..httpClientAdapter = this,
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final request = SentRequest(
      options.method,
      options.uri.path.substring(1),
      options.queryParameters,
      options.data,
    );
    requests.add(request);
    final reply = replies['${request.method} ${request.path}'];
    if (reply != null) return reply(request);
    if (request.method == 'GET') return jsonReply(page([]));
    return jsonReply({'detail': 'unexpected request'}, status: 500);
  }

  @override
  void close({bool force = false}) {}
}

class SignedIn extends AuthState {
  @override
  Future<AuthStatus> build() async => const AuthStatus.authenticated(
    serverUrl: 'https://paperless.test',
    token: 'test-token',
  );
}

/// The in-memory database is the session's own; no keystore is asked.
class _OwnCache implements CacheOwner {
  @override
  Future<bool> claim(String? account) async => true;
}

AppDatabase memoryDatabase() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

List<Override> serverOverrides(FakeServer server, AppDatabase database) => [
  paperlessApiProvider.overrideWithValue(server.api),
  appDatabaseProvider.overrideWithValue(database),
  authStateProvider.overrideWith(SignedIn.new),
  cacheOwnerProvider.overrideWithValue(_OwnCache()),
];

/// Where the screen under test navigated to, newest last.
class Visits {
  final all = <({String location, Object? extra})>[];
}

/// Puts [screen] one level above a root page, so it can pop. Every location
/// in [destinations] is a stub that records how it was reached.
Future<Visits> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  List<Override> overrides = const [],
  List<String> destinations = const [],
  Size size = const Size(600, 1000),
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  final visits = Visits();
  final router = GoRouter(
    initialLocation: '/under-test',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const Scaffold(body: Text('root page')),
        routes: [GoRoute(path: 'under-test', builder: (_, __) => screen)],
      ),
      for (final location in destinations)
        GoRoute(
          path: location,
          builder: (_, state) {
            visits.all.add((
              location: state.uri.toString(),
              extra: state.extra,
            ));
            return Scaffold(body: Text('destination $location'));
          },
        ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      // The app resolves the session before any of these screens can open.
      child: Consumer(
        builder: (_, ref, child) {
          ref.watch(authStateProvider);
          return child!;
        },
        child: localizedRouterApp(
          routerConfig: router,
          locale: locale,
          theme: theme,
        ),
      ),
    ),
  );
  return visits;
}

/// Pumps until [done], letting real file and isolate work finish between
/// frames. Waits on the condition; the bound only stops a broken test.
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() done, {
  String reason = 'condition',
}) async {
  final watch = Stopwatch()..start();
  while (!done()) {
    if (watch.elapsed > const Duration(seconds: 30)) {
      fail('Timed out waiting for $reason');
    }
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> pumpUntilFound(WidgetTester tester, Finder finder) => pumpUntil(
  tester,
  () => finder.evaluate().isNotEmpty,
  reason: finder.toString(),
);

/// A temporary directory removed after the test.
Directory tempDir() {
  final dir = Directory.systemTemp.createTempSync('screen_test_');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  return dir;
}

String writeJpeg(
  Directory dir,
  String name, {
  int width = 40,
  int height = 60,
}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(200, 200, 200));
  final file = File('${dir.path}/$name')
    ..writeAsBytesSync(img.encodeJpg(image));
  return file.path;
}

void mockChannel(
  WidgetTester tester,
  String name,
  Future<Object?>? Function(MethodCall call) handler,
) {
  final channel = MethodChannel(name);
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, handler);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

/// Points `getTemporaryDirectory()` at [dir]; a null [dir] makes it fail, the
/// way a device with no usable cache directory would.
void mockTempDirectory(WidgetTester tester, Directory? dir) => mockChannel(
  tester,
  'plugins.flutter.io/path_provider',
  (call) async =>
      dir == null ? throw PlatformException(code: 'unavailable') : dir.path,
);
