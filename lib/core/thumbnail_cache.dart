import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Custom cache manager for document thumbnails with 200MB LRU eviction.
class ThumbnailCacheManager {
  static const key = 'paperless_thumbnails';

  /// Replaces the disk cache in widget tests. The real one does file I/O that
  /// finishes at an unpredictable time and then starts a cleanup timer.
  @visibleForTesting
  static BaseCacheManager? debugOverride;

  static BaseCacheManager get instance => debugOverride ?? _instance;

  static final _instance = CacheManager(
    Config(
      key,
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 2000,
      repo: JsonCacheInfoRepository(databaseName: key),
      fileService: HttpFileService(),
    ),
  );
}
