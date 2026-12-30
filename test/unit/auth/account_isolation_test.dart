// Nothing of one account may reach, or show on, another (#152).
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/core/auth/account_key.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/cache_provider.dart';
import 'package:paperless_go/core/database/cache_repository.dart';
import 'package:paperless_go/core/database/database_provider.dart';
import 'package:paperless_go/core/services/connectivity_service.dart';
import 'package:paperless_go/core/services/document_lock_service.dart';
import 'package:paperless_go/core/services/template_service.dart';
import 'package:paperless_go/core/services/export_destination_providers.dart';
import 'package:paperless_go/core/services/export_destination_service.dart';
import 'package:paperless_go/core/services/pending_upload_store.dart';
import 'package:paperless_go/core/services/upload_decision.dart';
import 'package:paperless_go/core/services/upload_queue_service.dart';
import 'package:paperless_go/features/ai_chat/chat_notifier.dart';
import 'package:paperless_go/features/ai_chat/chat_service.dart';
import 'package:paperless_go/features/ai_chat/native_chat_providers.dart';
import 'package:paperless_go/features/documents/ai_edit_trail_notifier.dart';
import 'package:paperless_go/features/scanner/upload_notifier.dart';
import 'package:paperless_go/features/upload_queue/queue_row_status.dart';
import 'package:paperless_go/features/upload_queue/upload_queue_notifier.dart';

import '../../helpers/fake_saf.dart';
import '../../helpers/screen_harness.dart';

const _a = 'https://a.test';
const _b = 'https://b.test';

final _plain = SecureStorageService();

class _Storage extends SecureStorageService {
  Completer<void>? holdUrl;
  String? refuseToken;

  @override
  Future<void> saveServerUrl(String url) async {
    await holdUrl?.future;
    await super.saveServerUrl(url);
  }

  @override
  Future<void> saveApiToken(String token) async {
    if (token == refuseToken) throw PlatformException(code: 'keystore');
    await super.saveApiToken(token);
  }
}

class _Uploads extends PaperlessApi {
  _Uploads() : super(Dio());

  final attempted = <String>[];
  Future<void> Function()? onUpload;

  @override
  Future<String> uploadDocument({
    required String filePath,
    required String filename,
    String? title,
    int? correspondent,
    int? documentType,
    int? storagePath,
    List<int>? tags,
    DateTime? created,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    attempted.add(filePath);
    await onUpload?.call();
    return 'task';
  }
}

class _Online extends ConnectivityNotifier {
  @override
  bool build() => true;
}

class _SlowChat extends ChatService {
  _SlowChat() : super(Dio());

  final asked = Completer<void>();
  final answer = Completer<ChatMessage>();

  @override
  Future<ChatMessage> sendMessage(String message, List<ChatMessage> history) {
    asked.complete();
    return answer.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late CacheRepository cache;
  late Directory root;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'server_url': _a,
      'api_token': 'a',
    });
    database = memoryDatabase();
    cache = CacheRepository(database);
    root = tempDir();
  });

  tearDown(() => database.close());

  Future<ProviderContainer> signedIn({
    SecureStorageService? storage,
    List<Override> overrides = const [],
  }) async {
    final secure = storage ?? _plain;
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(secure),
        authServiceProvider.overrideWithValue(AuthService(storage: secure)),
        appDatabaseProvider.overrideWithValue(database),
        cacheRepositoryProvider.overrideWithValue(cache),
        exportDestinationServiceProvider.overrideWithValue(
          ExportDestinationService(storage: _plain, saf: FakeSaf()),
        ),
        pendingUploadStoreProvider.overrideWith(
          (ref) async => PendingUploadStore(Directory('${root.path}/queue')),
        ),
        connectivityNotifierProvider.overrideWith(_Online.new),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    container.listen(authStateProvider, (_, _) {});
    await container.read(authStateProvider.future);
    return container;
  }

  Future<void> switchTo(
    ProviderContainer container,
    String url,
    String token,
  ) => container
      .read(authStateProvider.notifier)
      .switchSession(url, token, undo: () async {});

  File source() => File('${root.path}/scan.pdf')..writeAsStringSync('PDF');

  test('Paperless-AI settings stay with their account', () async {
    FlutterSecureStorage.setMockInitialValues({
      'server_url': _a,
      'api_token': 'a',
      // Saved before they were per account.
      'ai_chat_url': 'https://ai.a.test',
      'ai_chat_username': 'alice',
      'ai_chat_password': 'secret',
    });
    final container = await signedIn();
    for (final provider in [
      aiChatUrlProvider,
      aiChatUsernameProvider,
      aiChatPasswordProvider,
    ]) {
      container.listen(provider, (_, _) {});
    }
    container.listen(chatServiceProvider, (_, _) {});
    await pumpEventQueue();
    expect(container.read(aiChatUrlProvider), 'https://ai.a.test');
    final first = container.read(chatServiceProvider);
    expect(first, isNotNull);

    await switchTo(container, _b, 'b');
    await pumpEventQueue();
    expect(container.read(aiChatUrlProvider), isNull);
    expect(container.read(aiChatPasswordProvider), isNull);
    expect(container.read(chatServiceProvider), isNull);

    await switchTo(container, _a, 'a');
    await pumpEventQueue();
    expect(container.read(aiChatPasswordProvider), 'secret');
    // A new service, without the old one's session.
    expect(container.read(chatServiceProvider), isNot(same(first)));

    await container.read(authStateProvider.notifier).logout();
    await pumpEventQueue();
    expect(container.read(aiChatUrlProvider), isNull);
    expect(container.read(aiChatUsernameProvider), isNull);
    expect(container.read(aiChatPasswordProvider), isNull);
  });

  test('a late Paperless-AI reply does not enter a cleared chat', () async {
    final service = _SlowChat();
    final container = await signedIn(
      overrides: [
        chatServiceProvider.overrideWithValue(service),
        nativeChatAvailableProvider.overrideWithValue(false),
      ],
    );
    container.listen(chatNotifierProvider, (_, _) {});
    final sending = container
        .read(chatNotifierProvider.notifier)
        .sendMessage('hello');
    await service.asked.future;
    await switchTo(container, _b, 'b');
    service.answer.complete(ChatMessage(role: 'assistant', content: 'from A'));
    await sending;

    expect(container.read(chatNotifierProvider).messages, isEmpty);
  });

  test('an upload that fails after a switch is queued for its own', () async {
    late ProviderContainer container;
    final api = _Uploads()
      ..onUpload = () async {
        await switchTo(container, _b, 'b');
        throw DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.connectionError,
        );
      };
    container = await signedIn(
      overrides: [paperlessApiProvider.overrideWithValue(api)],
    );
    await container
        .read(uploadNotifierProvider.notifier)
        .uploadFile(filePath: source().path, filename: 'scan.pdf');

    final row = (await cache.getPendingUploads()).single;
    expect(row.serverUrl, _a);
    expect(row.accountId, accountKey(_a, 'a'));
  });

  test('a switch during PDF generation does not redirect the scan', () async {
    final api = _Uploads();
    // Holds the PDF back until the switch is done.
    final directory = Completer<String>();
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) => directory.future);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final container = await signedIn(
      overrides: [paperlessApiProvider.overrideWithValue(api)],
    );
    final upload = container
        .read(uploadNotifierProvider.notifier)
        .uploadScannedImages(imagePaths: [writeJpeg(root, 'page.jpg')]);
    await switchTo(container, _b, 'b');
    directory.complete(root.path);
    await upload;

    expect(api.attempted, isEmpty);
    expect((await cache.getPendingUploads()).single.serverUrl, _a);
  });

  test('another account on the same server does not send the row', () async {
    await cache.enqueueUpload(
      filePath: source().path,
      filename: 'scan.pdf',
      serverUrl: _a,
      accountId: accountKey(_a, 'other'),
    );
    var row = (await cache.getPendingUploads()).single;
    final mine = accountKey(_a, 'a');
    expect(
      decideUpload(
        row,
        activeServer: _a,
        activeAccount: mine,
        fileExists: true,
      ),
      isA<SkipUpload>(),
    );
    expect(
      queueRowStatus(row, activeServer: _a, activeAccount: mine),
      QueueRowStatus.otherAccount,
    );

    // Retry is the user's choice to send it with this account.
    final api = _Uploads();
    final container = await signedIn(
      overrides: [paperlessApiProvider.overrideWithValue(api)],
    );
    await container.read(uploadQueueActionsProvider.notifier).retry(row);
    await pumpEventQueue();
    expect(api.attempted, hasLength(1));
  });

  test('switching sends the uploads waiting for that server', () async {
    final api = _Uploads();
    final container = await signedIn(
      overrides: [paperlessApiProvider.overrideWithValue(api)],
    );
    await cache.enqueueUpload(
      filePath: source().path,
      filename: 'scan.pdf',
      serverUrl: _b,
      accountId: accountKey(_b, 'b'),
    );
    container.listen(uploadQueueServiceProvider, (_, _) {});
    final queue = container.read(uploadQueueServiceProvider.notifier);
    await queue.debugActiveDrain;
    expect(api.attempted, isEmpty);

    await switchTo(container, _b, 'b');
    await pumpEventQueue();
    await queue.debugActiveDrain;
    expect(api.attempted, hasLength(1));
  });

  for (final failing in [false, true]) {
    test("a switch never shows or caches the other's tags "
        '(old request still running: $failing)', () async {
      final slow = Completer<void>();
      final requested = Completer<void>();
      final first = FakeServer(url: _a);
      first.replies['GET api/tags/'] = (_) async {
        requested.complete();
        if (failing) await slow.future;
        return jsonReply(page([named(1, 'private')]));
      };
      final second = FakeServer(url: _b)
        ..on('GET api/tags/', {'detail': 'no'}, status: 500);
      final container = await signedIn(
        overrides: [
          paperlessApiProvider.overrideWith((ref) {
            final url = ref.watch(
              authStateProvider.select((s) => s.valueOrNull?.serverUrl),
            );
            return url == _b ? second.api : first.api;
          }),
        ],
      );
      container.listen(tagsProvider, (_, _) {});
      await requested.future;
      if (!failing) await container.read(tagsProvider.future);

      await switchTo(container, _b, 'b');
      await pumpEventQueue();
      slow.complete();
      await pumpEventQueue();

      expect(container.read(tagsProvider).valueOrNull ?? const {}, isEmpty);
      expect(await cache.getCachedTags(), isEmpty);
    });
  }

  test('the API client is kept while the session is the same', () async {
    final container = await signedIn();
    final client = container.read(dioProvider);
    await switchTo(container, _a, 'a');
    expect(container.read(dioProvider), same(client));
  });

  test('locks, templates and AI history stay with their server', () async {
    final container = await signedIn();
    await container.read(documentLockServiceProvider).lock(5);
    await container.read(templateServiceProvider).create(name: 'Filed');
    container.listen(aiEditTrailProvider(5), (_, _) {});
    await container.read(aiEditTrailProvider(5).notifier).recordEdits({
      'title': (oldValue: 'a', newValue: 'b'),
    }, 'chat');
    container.listen(lockedDocumentIdsProvider, (_, _) {});
    await container.read(lockedDocumentIdsProvider.future);

    await switchTo(container, _b, 'b');
    // Until the new set is loaded, the old one must not unlock anything.
    expect(container.read(lockedDocumentIdsProvider).isLocked(9), isTrue);
    expect(await container.read(lockedDocumentIdsProvider.future), isEmpty);
    expect(await container.read(templateServiceProvider).getAll(), isEmpty);
    expect(await container.read(aiEditTrailProvider(5).future), isEmpty);

    await switchTo(container, _a, 'a');
    expect(await container.read(lockedDocumentIdsProvider.future), {5});
    expect(await container.read(aiEditTrailProvider(5).future), hasLength(1));
  });

  test('a failed token write leaves no token', () async {
    final storage = _Storage()..refuseToken = 'b';
    await expectLater(
      AuthService(storage: storage).saveSession(_b, 'b'),
      throwsA(isA<PlatformException>()),
    );
    expect(await _plain.getApiToken(), isNull);
  });

  test('the session is restored even when the profiles are not', () async {
    final storage = _Storage()..refuseToken = 'b';
    final container = await signedIn(storage: storage);
    await expectLater(
      container
          .read(authStateProvider.notifier)
          .switchSession(
            _b,
            'b',
            undo: () async => throw PlatformException(code: 'keystore'),
          ),
      throwsA(isA<PlatformException>()),
    );
    expect(await _plain.getServerUrl(), _a);
    expect(await _plain.getApiToken(), 'a');
  });

  test('signing out during a switch leaves no token behind', () async {
    final storage = _Storage();
    final container = await signedIn(storage: storage);
    final held = storage.holdUrl = Completer<void>();
    final switching = switchTo(container, _b, 'b');
    await pumpEventQueue();
    final signingOut = container.read(authStateProvider.notifier).logout();
    await pumpEventQueue();
    held.complete();
    await Future.wait([switching, signingOut]);

    expect(await _plain.getApiToken(), isNull);
    expect(await _plain.getServerUrl(), isNull);
  });
}
