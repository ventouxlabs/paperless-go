import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_provider.dart';

/// Where the inbox starts for one server.
///
/// Paperless puts every document with an inbox tag in the inbox, which for
/// someone who never sorted is the whole archive. "Start fresh" hides those
/// added up to [since] in this app only; their tags stay as they are.
@immutable
class InboxStart {
  const InboxStart({this.since, this.answered = false});

  /// Only documents added after this moment are shown; null shows all.
  final DateTime? since;

  /// Whether the user has already chosen, so the app does not offer again.
  final bool answered;

  static const _all = 'all';

  static InboxStart _parse(Object? stored) {
    if (stored == _all) return const InboxStart(answered: true);
    final since = stored is String ? DateTime.tryParse(stored) : null;
    return InboxStart(since: since, answered: since != null);
  }

  String? get _stored =>
      since?.toUtc().toIso8601String() ?? (answered ? _all : null);
}

// Hand-written like startScreenProvider: it needs no generated family.
final inboxStartProvider =
    AsyncNotifierProvider<InboxStartNotifier, InboxStart>(
  InboxStartNotifier.new,
);

class InboxStartNotifier extends AsyncNotifier<InboxStart> {
  String? _serverUrl;

  /// Never errors: if storage cannot be read, the inbox shows everything.
  @override
  Future<InboxStart> build() async {
    final serverUrl = _serverUrl = ref.watch(
      authStateProvider.select((auth) => auth.valueOrNull?.serverUrl),
    );
    if (serverUrl == null) return const InboxStart(answered: true);
    try {
      return InboxStart._parse((await _read())[serverUrl]);
    } on Exception catch (e) {
      debugPrint('Inbox start could not be read, showing all: $e');
      return const InboxStart(answered: true);
    }
  }

  /// Applies [start] to the current server once it is saved. Returns false,
  /// with nothing changed, if it could not be saved.
  Future<bool> set(InboxStart start) async {
    final serverUrl = _serverUrl;
    if (serverUrl == null) return false;
    try {
      final all = await _read();
      final stored = start._stored;
      if (stored == null) {
        all.remove(serverUrl);
      } else {
        all[serverUrl] = stored;
      }
      await ref.read(secureStorageProvider).saveInboxStarts(jsonEncode(all));
    } on Exception catch (e) {
      debugPrint('Inbox start could not be saved: $e');
      return false;
    }
    // After a switch to another server, the state belongs to that one.
    if (serverUrl == _serverUrl) state = AsyncData(start);
    return true;
  }

  Future<Map<String, dynamic>> _read() async {
    final json = await ref.read(secureStorageProvider).getInboxStarts();
    if (json == null) return {};
    final decoded = jsonDecode(json);
    return decoded is Map<String, dynamic> ? decoded : {};
  }
}
