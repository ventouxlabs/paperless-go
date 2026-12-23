// The clean-up of old temporary files as main() runs it: with the real upload
// queue, and before the first screen can make or receive a file.

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/app.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/cache_repository.dart';
import 'package:paperless_go/main.dart' as app;

import '../helpers/screen_harness.dart';

void main() {
  testWidgets('main() deletes what an earlier run left and nothing else', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('start_up_');
    addTearDown(() => root.deleteSync(recursive: true));
    final cache = Directory('${root.path}/cache')..createSync();
    final documents = Directory('${root.path}/documents')..createSync();
    File cached(String name) => File('${cache.path}/$name');

    final leftovers = [
      cached('enhanced_1766400000000_0.jpg'),
      cached('scan_1766400000000000_1.pdf'),
      cached('mlkit_docscan_ui_client/1.jpg'),
      cached('share_plus/old.pdf'),
    ];
    final kept = [
      // Waiting in the queue, received, and perhaps still being read.
      cached('scan_1766400000000000_2.pdf'),
      cached('share_1766400000000_Bill.pdf'),
      cached('share_plus/new.pdf'),
    ];
    for (final file in [...leftovers, ...kept]) {
      file.createSync(recursive: true);
    }
    leftovers.last.setLastModifiedSync(
      DateTime.now().subtract(const Duration(days: 2)),
    );
    await tester.runAsync(() async {
      final db = AppDatabase(
        NativeDatabase(File('${documents.path}/paperless_cache.sqlite')),
      );
      await CacheRepository(db)
          .enqueueUpload(filePath: kept.first.path, filename: 'Queued.pdf');
      await db.close();
    });

    // Made by this run as soon as it can: the app asks for a shared file right
    // after the first frame.
    final made = cached('scan_1766400000000000_3.pdf');
    final messenger = tester.binding.defaultBinaryMessenger;
    void answer(String channel, Object? Function(MethodCall) reply) {
      final method = MethodChannel(channel);
      messenger.setMockMethodCallHandler(method, (call) async => reply(call));
      addTearDown(() => messenger.setMockMethodCallHandler(method, null));
    }

    answer(
      'plugins.flutter.io/path_provider',
      (call) => call.method == 'getTemporaryDirectory'
          ? cache.path
          : documents.path,
    );
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    answer('dexterous.com/flutter/local_notifications', (_) => true);
    answer('com.ventoux.paperlessgo/share', (_) {
      made.createSync();
      return null;
    });
    answer('dev.fluttercommunity.plus/connectivity', (_) => ['wifi']);
    answer('dev.fluttercommunity.plus/connectivity_status', (_) => null);
    answer('com.ventoux.paperlessgo/share_stream', (_) => null);
    FlutterSecureStorage.setMockInitialValues({});

    app.main();
    await pumpUntil(
      tester,
      () => made.existsSync() && !leftovers.any((file) => file.existsSync()),
      reason: 'the clean-up',
    );
    expect(find.byType(PaperlessGoApp), findsOneWidget);
    expect(
      [for (final file in [...kept, made]) if (!file.existsSync()) file.path],
      isEmpty,
    );

    // main() never disposes its container.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PaperlessGoApp)),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async => container.dispose());
  });
}
