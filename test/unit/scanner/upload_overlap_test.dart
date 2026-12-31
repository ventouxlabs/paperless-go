import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/features/scanner/upload_notifier.dart';

class _Api implements PaperlessApi {
  final uploads = <Completer<String>>[];
  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName == #uploadDocument) {
      uploads.add(Completer());
      return uploads.last.future;
    }
    return super.noSuchMethod(i);
  }
}

void main() {
  test(
    'a late answer about an earlier upload is not shown as the next one',
    () async {
      final api = _Api();
      final c = ProviderContainer(
        overrides: [paperlessApiProvider.overrideWithValue(api)],
      );
      addTearDown(c.dispose);
      Future<void> upload(String name) => c
          .read(uploadNotifierProvider(name).notifier)
          .uploadFile(filePath: name, filename: name, isShown: () => true);
      final first = upload('a.pdf');
      final second = upload('b.pdf');
      api.uploads[1].complete('task-b');
      await second;
      api.uploads[0].complete('task-a');
      await first;
      expect(c.read(uploadNotifierProvider('b.pdf')).taskId, 'task-b');
    },
  );
}
