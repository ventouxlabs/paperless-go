@Timeout(Duration(minutes: 5))
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/core/models/document_template.dart';
import 'package:paperless_go/features/scanner/template_check.dart';

import 'live_server.dart';

void main() {
  group('a template whose metadata was deleted', () {
    late PaperlessApi api;

    setUpAll(() => createUser('templater'));
    setUp(() async => api = liveApi(await createToken('templater')));

    Future<String> upload(DocumentTemplate template) async {
      final file = await textFile('Filed with a template.\n');
      return api.uploadDocument(
        filePath: file.path,
        filename: 'letter.txt',
        correspondent: template.correspondentId,
        documentType: template.documentTypeId,
        storagePath: template.storagePathId,
        tags: template.tagIds,
      );
    }

    test('is applied without it, and the upload is accepted', () async {
      final correspondent = await api.createCorrespondent({'name': 'Sender'});
      final documentType = await api.createDocumentType({'name': 'Letter'});
      final path = await api.createStoragePath({
        'name': 'Post',
        'path': 'post/{{ title }}',
      });
      final kept = await api.createTag({'name': 'Kept'});
      final deleted = await api.createTag({'name': 'Deleted'});
      final template = DocumentTemplate(
        id: 1,
        name: 'Post',
        correspondentId: correspondent.id,
        documentTypeId: documentType.id,
        storagePathId: path.id,
        tagIds: [kept.id, deleted.id],
      );
      expect((await checkTemplate(template, api)).template, template);

      await api.deleteCorrespondent(correspondent.id);
      await api.deleteStoragePath(path.id);
      await api.deleteTag(deleted.id);
      // Why the app checks: the server refuses the whole upload.
      await expectLater(
        upload(template),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            400,
          ),
        ),
      );

      final checked = await checkTemplate(template, api);
      expect(
        (
          checked.droppedCorrespondent,
          checked.droppedDocumentType,
          checked.droppedStoragePath,
          checked.droppedTags,
        ),
        (true, false, true, 1),
      );
      final document = await api.getDocument(
        await uploadedDocument(api, await upload(checked.template)),
      );
      expect(document.correspondent, isNull);
      expect(document.documentType, documentType.id);
      expect(document.storagePath, isNull);
      expect(document.tags, [kept.id]);
    });
  }, skip: liveSkip);
}
