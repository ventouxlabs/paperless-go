// Android draws the app behind the system navigation bar: 48 px at the bottom
// in portrait, or at either side in landscape with 3-button navigation. On screens
// without the bottom tabs, nothing the user can scroll or tap may end up there.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/models/document.dart';
import 'package:paperless_go/core/services/document_lock_service.dart';
import 'package:paperless_go/core/services/export_destination_providers.dart';
import 'package:paperless_go/core/services/export_destination_service.dart';
import 'package:paperless_go/core/services/template_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/features/ai_chat/chat_notifier.dart';
import 'package:paperless_go/features/ai_chat/chat_screen.dart';
import 'package:paperless_go/features/ai_chat/native_chat_providers.dart';
import 'package:paperless_go/features/custom_fields/custom_fields_screen.dart';
import 'package:paperless_go/features/documents/document_detail_notifier.dart';
import 'package:paperless_go/features/documents/document_detail_screen.dart';
import 'package:paperless_go/features/documents/documents_notifier.dart';
import 'package:paperless_go/features/documents/filter_bottom_sheet.dart';
import 'package:paperless_go/features/inbox/inbox_notifier.dart';
import 'package:paperless_go/features/inbox/inbox_screen.dart';
import 'package:paperless_go/features/labels/labels_screen.dart';
import 'package:paperless_go/features/scanner/enhance_screen.dart';
import 'package:paperless_go/features/scanner/pdf_preview_screen.dart';
import 'package:paperless_go/features/scanner/scan_review_screen.dart';
import 'package:paperless_go/features/scanner/upload_screen.dart';
import 'package:paperless_go/features/search/search_screen.dart';
import 'package:paperless_go/features/search/similar_screen.dart';
import 'package:paperless_go/features/settings/settings_screen.dart';
import 'package:paperless_go/features/templates/templates_screen.dart';
import 'package:paperless_go/features/trash/trash_screen.dart';
import 'package:paperless_go/features/upload_queue/upload_queue_notifier.dart';
import 'package:paperless_go/features/upload_queue/upload_queue_screen.dart';
import 'package:paperless_go/features/workflows/workflow_detail_screen.dart';
import 'package:paperless_go/features/workflows/workflows_screen.dart';
import 'package:paperless_go/shared/widgets/metadata_sheet.dart';

import '../helpers/fake_saf.dart';
import '../helpers/fake_thumbnail_cache.dart';
import '../helpers/screen_harness.dart';

const _bar = 48.0;

class _Detail extends DocumentDetail {
  @override
  Future<Document> build(int id) async =>
      Document(id: id, title: 'Report', content: 'line\n' * 80);
}

class _Unlocked extends Fake implements DocumentLockService {
  @override
  Future<bool> isLocked(int documentId) async => false;

  @override
  Future<Set<int>> getLockedIds() async => {};
}

class _Chat extends ChatNotifier {
  @override
  ChatState build() => const ChatState();
}

class _Inbox extends InboxNotifier {
  @override
  Future<InboxState> build() async => const InboxState(
    documents: [Document(id: 1, title: 'Letter')],
    totalCount: 1,
    hasMore: false,
  );
}

PendingUpload _upload(int id) => PendingUpload(
  id: id,
  filePath: '/queue/$id.pdf',
  filename: '$id.pdf',
  queuedAt: DateTime(2026, 8, 1),
  retryCount: 0,
  isFailed: false,
  serverUrl: 'https://paperless.test',
);

Map<String, dynamic> _workflow(int id) => {
  'id': id,
  'name': 'Workflow $id',
  'enabled': true,
  'triggers': <Object>[],
  'actions': <Object>[],
};

void main() {
  late FakeServer server;
  late AppDatabase database;
  late Directory dir;
  late List<String> pages;

  setUp(() {
    useFakeThumbnailCache();
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Paperless Go',
      packageName: 'test',
      version: '9.8.7',
      buildNumber: '65',
      buildSignature: '',
    );
    final documents = page([
      for (var i = 1; i < 40; i++) {'id': i, 'title': 'Document $i'},
    ]);
    server = FakeServer()
      ..on('GET api/documents/', documents)
      ..on('GET api/trash/', documents)
      ..on('GET api/tags/', page([for (var i = 1; i < 40; i++) named(i, 'T$i')]))
      ..on('GET api/workflows/', page([for (var i = 1; i < 40; i++) _workflow(i)]))
      ..on(
        'GET api/custom_fields/',
        page([
          for (var i = 1; i < 40; i++)
            {'id': i, 'name': 'Field $i', 'data_type': 'string'},
        ]),
      );
    database = memoryDatabase();
    dir = tempDir();
    pages = [writeJpeg(dir, 'a.jpg'), writeJpeg(dir, 'b.jpg')];
  });

  tearDown(() => database.close());

  /// Shows [screen] with the navigation bar in the place [bar] gives.
  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    FakeViewPadding bar = const FakeViewPadding(bottom: _bar),
    double width = 400,
  }) async {
    tester.view
      ..padding = bar
      ..viewPadding = bar;
    mockTempDirectory(tester, dir);
    await pumpScreen(
      tester,
      screen,
      size: bar.bottom == 0 ? const Size(900, 700) : Size(width, 800),
      overrides: [
        ...serverOverrides(server, database),
        documentDetailProvider(7).overrideWith(_Detail.new),
        documentLockServiceProvider.overrideWithValue(_Unlocked()),
        inboxNotifierProvider.overrideWith(_Inbox.new),
        pendingUploadsProvider.overrideWith(
          (ref) => Stream.value([for (var i = 1; i < 40; i++) _upload(i)]),
        ),
        chatNotifierProvider.overrideWith(_Chat.new),
        chatAvailableProvider.overrideWithValue(true),
        nativeChatAvailableProvider.overrideWithValue(true),
        exportDestinationServiceProvider.overrideWithValue(
          ExportDestinationService(
            storage: SecureStorageService(),
            saf: FakeSaf(),
          ),
        ),
      ],
    );
    // Some of these screens animate or work on files without end.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  /// Every scroll area, button and field that is not itself in a scroll area.
  void expectClearOfBar(WidgetTester tester, Finder within) {
    final screen = tester.view.physicalSize;
    final inset = tester.view.viewPadding;
    final checked = find
        .descendant(
          of: within,
          matching: find.byWidgetPredicate(
            (w) =>
                w is Scrollable ||
                w is ButtonStyleButton ||
                w is IconButton ||
                w is FloatingActionButton ||
                w is Slider ||
                w is TextField,
          ),
        )
        .evaluate()
        .where((e) => Scrollable.maybeOf(e) == null);
    expect(checked, isNotEmpty);
    for (final element in checked) {
      final rect = tester.getRect(find.byElementPredicate((e) => e == element));
      expect(
        rect.bottom,
        lessThanOrEqualTo(screen.height - inset.bottom),
        reason: '${element.widget} is under the navigation bar',
      );
      expect(
        rect.right,
        lessThanOrEqualTo(screen.width - inset.right),
        reason: '${element.widget} is under the bar on the right',
      );
      expect(
        rect.left,
        greaterThanOrEqualTo(inset.left),
        reason: '${element.widget} is under the bar on the left',
      );
    }
  }

  final screens = <String, Widget Function()>{
    'chat about a document': () =>
        const ChatScreen(documentId: 7, documentTitle: 'Report'),
    'custom fields': () => const CustomFieldsScreen(),
    'document detail': () => const DocumentDetailScreen(documentId: 7),
    'enhance': () => EnhanceScreen(imagePaths: pages),
    'labels': () => const LabelsScreen(),
    'PDF preview of a scan': () => PdfPreviewScreen(imagePaths: pages),
    'scan review': () => ScanReviewScreen(imagePaths: pages),
    'search': () => const SearchScreen(),
    'settings': () => const SettingsScreen(),
    'similar documents': () => const SimilarScreen(documentId: 7),
    'templates': () => const TemplatesScreen(),
    'trash': () => const TrashScreen(),
    'upload': () => UploadScreen(params: {'filePath': pages.first, 'filename': 'a.jpg'}),
    'upload queue': () => const UploadQueueScreen(),
    'workflow detail': () => const WorkflowDetailScreen(workflowId: 1),
    'workflows': () => const WorkflowsScreen(),
  };

  // What each list shows once loaded, so no list is checked while empty.
  const rows = {
    'custom fields': 'Field 1',
    'labels': 'T1',
    'search': 'Document 1',
    'similar documents': 'Document 1',
    'templates': 'Template 1',
    'trash': 'Document 1',
    'upload queue': '1.pdf',
    'workflow detail': 'Workflow 1',
    'workflows': 'Workflow 1',
  };

  for (final MapEntry(key: name, value: build) in screens.entries) {
    for (final (place, bar) in const [
      ('bottom', FakeViewPadding(bottom: _bar)),
      ('right', FakeViewPadding(right: _bar)),
      ('left', FakeViewPadding(left: _bar)),
    ]) {
      testWidgets('$name, bar at the $place', (
        tester,
      ) async {
        final screen = build();
        if (name == 'templates') {
          for (var i = 1; i < 40; i++) {
            await TemplateService(database).create(name: 'Template $i');
          }
        }
        await pump(tester, screen, bar: bar);
        if (name == 'search') {
          await tester.enterText(find.byType(TextField), 'document');
          await tester.testTextInput.receiveAction(TextInputAction.search);
          await tester.pumpAndSettle();
        }
        if (rows[name] case final row?) expect(find.text(row), findsWidgets);
        expectClearOfBar(tester, find.byWidget(screen));
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }

  testWidgets('the last setting scrolls clear of the bar', (tester) async {
    await pump(tester, const SettingsScreen());
    final last = find.textContaining('9.8.7');
    await tester.scrollUntilVisible(last, 300);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getRect(last).bottom, lessThan(800 - _bar));
  });

  testWidgets('screens add no space of their own when there is no bar', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const WorkflowsScreen(),
      overrides: serverOverrides(server, database),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(ListView)).bottom, 1000);
  });

  final sheets = <String, (Widget, String)>{
    'details': (MetadataSheet(onSave: (_) {}), 'Save'),
    'filter': (
      FilterBottomSheet(
        currentFilter: const DocumentsFilter(),
        onApply: (_) {},
      ),
      'Apply',
    ),
  };
  for (final MapEntry(key: name, value: (sheet, button)) in sheets.entries) {
    testWidgets('the $name sheet keeps its button clear of the bar', (
      tester,
    ) async {
      await pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => sheet,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final rect = tester.getRect(
        find.ancestor(
          of: find.textContaining(button),
          matching: find.byType(FilledButton),
        ),
      );
      expect(rect.bottom, lessThanOrEqualTo(800 - _bar));
    });
  }

  for (final count in [1, 20]) {
    testWidgets('the template picker keeps the last of $count clear of the bar', (
      tester,
    ) async {
      for (var i = 0; i < count; i++) {
        await TemplateService(database).create(name: 'Bill ${10 + i}');
      }
      await pump(
        tester,
        UploadScreen(params: {'filePath': pages.first, 'filename': 'a.jpg'}),
      );
      await tester.tap(find.byTooltip('Apply template'));
      await tester.pumpAndSettle();
      final row = find.widgetWithText(ListTile, 'Bill ${9 + count}');
      final list = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(row, 100, scrollable: list);
      await tester.pumpAndSettle();
      expect(tester.getRect(row).bottom, lessThanOrEqualTo(800 - _bar));
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    });
  }

  testWidgets('the inbox edit sheet keeps its last button clear of the bar', (
    tester,
  ) async {
    // The test font is too wide for the card's buttons at 400.
    await pump(tester, const InboxScreen(), width: 600);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    final button = find.ancestor(
      of: find.byIcon(Icons.done_all),
      matching: find.byWidgetPredicate((w) => w is TextButton),
    );
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(800 - _bar));
  });
}
