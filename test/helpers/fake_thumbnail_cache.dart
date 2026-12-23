import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/thumbnail_cache.dart';

/// A thumbnail cache that only records what it was asked for. Nothing ever
/// loads, so thumbnails keep their placeholder.
class FakeThumbnailCache extends Fake implements BaseCacheManager {
  final requested = <String>[];

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) {
    requested.add(url);
    return const Stream.empty();
  }
}

/// Keeps the real thumbnail cache out of the current test. Call it from `setUp`
/// in every test file that shows the document detail screen: the real cache
/// reads from disk and then starts a ten second cleanup timer, which fails the
/// test with "A Timer is still pending" whenever the read finishes in time.
FakeThumbnailCache useFakeThumbnailCache() {
  final cache = FakeThumbnailCache();
  ThumbnailCacheManager.debugOverride = cache;
  addTearDown(() => ThumbnailCacheManager.debugOverride = null);
  return cache;
}
