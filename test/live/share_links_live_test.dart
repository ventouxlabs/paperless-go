@Timeout(Duration(minutes: 5))
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/core/models/share_link_options.dart';

import 'live_server.dart';

void main() {
  group('share links', () {
    const content = 'A letter to share.\n';
    late PaperlessApi editor;
    late PaperlessApi viewer;
    late int documentId;

    Future<Map<String, dynamic>> create(
      PaperlessApi api, {
      DateTime? expiration,
    }) => api.createShareLink(
      documentId: documentId,
      fileVersion: ShareLinkFileVersion.original,
      expiration: expiration,
    );

    /// Opens a link the way its recipient does, without signing in.
    Future<Response<String>> open(Object? slug) async {
      final dio = Dio();
      addTearDown(dio.close);
      return dio.get<String>(
        '$liveUrl/share/$slug',
        options: Options(followRedirects: false, validateStatus: (_) => true),
      );
    }

    List<Object?> ids(List<Map<String, dynamic>> links) => [
      for (final link in links) link['id'],
    ];

    setUpAll(() async {
      await createUser('share_editor');
      await createUser('share_viewer', permissions: viewOnly);
      final api = liveApi(await createToken('share_editor'));
      final file = await textFile(content);
      documentId = await uploadedDocument(
        api,
        await api.uploadDocument(filePath: file.path, filename: 'letter.txt'),
      );
      // The editor owns the document; the viewer may only see it.
      expect(
        await django('''
from django.contrib.auth.models import User
from documents.models import Document
from guardian.shortcuts import assign_perm
document = Document.objects.get(pk=$documentId)
assign_perm("view_document", User.objects.get(username="share_viewer"), document)
print(document.owner.username)
'''),
        'share_editor',
      );
    });

    setUp(() async {
      editor = liveApi(await createToken('share_editor'));
      viewer = liveApi(await createToken('share_viewer'));
    });

    tearDown(() => django(
      'from documents.models import ShareLink; '
      'ShareLink.objects.all().delete()',
    ));

    test('an editor creates, lists, opens and deletes them', () async {
      expect((await editor.getShareLinks(documentId)).links, isEmpty);
      final expiration = ShareLinkExpiry.sevenDays.expirationFrom(
        DateTime.now(),
      )!;
      final lasting = await create(editor);
      final timed = await create(editor, expiration: expiration);
      expect(lasting['expiration'], isNull);
      expect(timed['file_version'], 'original');
      expect(
        DateTime.parse(timed['expiration'] as String)
            .isAtSameMomentAs(expiration),
        isTrue,
      );

      var listed = await editor.getShareLinks(documentId);
      expect(listed.complete, isTrue);
      expect(ids(listed.links), [timed['id'], lasting['id']]);

      final opened = await open(timed['slug']);
      expect((opened.statusCode, opened.data), (200, content));

      await editor.deleteShareLink(timed['id'] as int);
      listed = await editor.getShareLinks(documentId);
      expect(ids(listed.links), [lasting['id']]);
      expect((await open(timed['slug'])).statusCode, 302);
    });

    test('an expired one no longer opens or shows', () async {
      final link = await create(
        editor,
        expiration: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      expect((await open(link['slug'])).statusCode, 302);
      expect((await editor.getShareLinks(documentId)).links, isEmpty);
    });

    test('a view-only user sees and deletes only their own', () async {
      final others = await create(editor);
      final own = await create(viewer);
      expect((await open(own['slug'])).data, content);

      var listed = await viewer.getShareLinks(documentId);
      expect(listed.complete, isFalse);
      expect(ids(listed.links), [own['id']]);
      expect(
        ids((await editor.getShareLinks(documentId)).links),
        unorderedEquals([own['id'], others['id']]),
      );

      await expectLater(
        viewer.deleteShareLink(others['id'] as int),
        throwsA(isA<DioException>()),
      );
      await viewer.deleteShareLink(own['id'] as int);
      listed = await viewer.getShareLinks(documentId);
      expect(listed.links, isEmpty);
      expect(ids((await editor.getShareLinks(documentId)).links), [
        others['id'],
      ]);
    });
  }, skip: liveSkip);
}
