@Timeout(Duration(minutes: 5))
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/features/inbox/inbox_notifier.dart';
import 'package:paperless_go/features/inbox/inbox_start.dart';

import 'live_server.dart';

/// Adds unowned documents [from] to [to] to the inbox and returns how many it
/// then holds. Document i was added [offset] after the first of January; its
/// own date runs the other way.
Future<String> _add(int from, int to, String offset) => django('''
from datetime import date, datetime, timedelta, timezone
from documents.models import Document, Tag
tag, _ = Tag.objects.get_or_create(name="Inbox", defaults={"is_inbox_tag": True})
base = datetime(2026, 1, 1, 8, 0, 0, 123456, tzinfo=timezone.utc)
for i in range($from, $to + 1):
    document = Document.objects.create(title=f"Letter {i}", content="x", checksum=f"{i:032d}", mime_type="application/pdf", created=date(2025, 6, 1) - timedelta(days=i))
    document.tags.add(tag)
    Document.objects.filter(pk=document.pk).update(added=base + $offset)
print(Document.objects.filter(tags__is_inbox_tag=True).count())
''');

void main() {
  group('start fresh in the inbox', () {
    // The server gives every later upload the inbox tag.
    tearDown(() => django(
      'from documents.models import Tag; '
      'Tag.objects.filter(name="Inbox").delete()',
    ));

    test('hides the older documents and changes nothing on the server',
        () async {
      await createUser('sorter');
      final token = await createToken('sorter');
      FlutterSecureStorage.setMockInitialValues({
        'server_url': liveUrl,
        'api_token': token,
      });
      final container = ProviderContainer(
        overrides: [paperlessApiProvider.overrideWithValue(liveApi(token))],
      );
      addTearDown(container.dispose);
      container.listen(inboxNotifierProvider, (_, _) {});
      Future<InboxState> load() async {
        await container.read(authStateProvider.future);
        container.invalidate(inboxNotifierProvider);
        return container.read(inboxNotifierProvider.future);
      }

      expect(await _add(1, 60, 'timedelta(minutes=i)'), '60');
      var inbox = await load();
      expect((inbox.totalCount, inbox.offerStartFresh), (60, true));
      expect(inbox.documents.first.title, 'Letter 60');
      expect(inbox.documents, hasLength(25));

      final notifier = container.read(inboxNotifierProvider.notifier);
      expect(await notifier.startFresh(inbox), isTrue);
      inbox = await load();
      expect(
        (inbox.totalCount, inbox.olderCount, inbox.offerStartFresh),
        (0, 60, false),
      );

      // One microsecond after the newest one that is hidden.
      expect(
        await _add(61, 61, 'timedelta(minutes=60, microseconds=1)'),
        '61',
      );
      inbox = await load();
      expect([for (final d in inbox.documents) d.title], ['Letter 61']);
      expect(inbox.olderCount, 60);

      await container
          .read(inboxStartProvider.notifier)
          .set(InboxStart(serverUrl: liveUrl, answered: true));
      inbox = await load();
      expect(
        (inbox.totalCount, inbox.documents.first.title),
        (61, 'Letter 61'),
      );
      expect(
        await django(
          'from documents.models import Document; '
          'print(Document.objects.filter(tags__is_inbox_tag=True).count())',
        ),
        '61',
      );
    });
  }, skip: liveSkip);
}
