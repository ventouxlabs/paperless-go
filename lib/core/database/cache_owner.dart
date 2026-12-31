import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'cache_provider.dart';

/// Whose data the offline lists are.
///
/// The owner is recorded next to the session and checked where the cache is
/// used, so a switch or sign-out cut short, or a clear that failed, cannot
/// hand one account's lists to another.
class CacheOwner {
  CacheOwner(this._ref);

  final Ref _ref;
  Future<void> _tail = Future.value();

  /// Empties the server cache unless it is [account]'s already. False when
  /// that could not be done: the cache must then be neither read nor written.
  Future<bool> claim(String? account) {
    if (account == null) return Future.value(false);
    // One at a time, so that a late clear cannot wipe what was just cached.
    final run = _tail.then((_) async {
      try {
        final storage = _ref.read(secureStorageProvider);
        if (await storage.getCacheOwner() == account) return true;
        await _ref.read(cacheRepositoryProvider).clearServerCache();
        await storage.saveCacheOwner(account);
        return true;
      } catch (e) {
        debugPrint('Offline lists unavailable: ${e.runtimeType}');
        return false;
      }
    });
    _tail = run;
    return run;
  }
}

final cacheOwnerProvider = Provider<CacheOwner>(CacheOwner.new);
