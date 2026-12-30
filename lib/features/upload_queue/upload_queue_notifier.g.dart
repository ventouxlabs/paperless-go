// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_queue_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$pendingUploadsHash() => r'cd564af291020e83bbba45df9f434fd68bfbc245';

/// Every queued upload, live.
///
/// Copied from [pendingUploads].
@ProviderFor(pendingUploads)
final pendingUploadsProvider =
    AutoDisposeStreamProvider<List<PendingUpload>>.internal(
      pendingUploads,
      name: r'pendingUploadsProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$pendingUploadsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef PendingUploadsRef = AutoDisposeStreamProviderRef<List<PendingUpload>>;
String _$uploadsNeedingAttentionHash() =>
    r'e47a739edb760e6ca177b6d4c37c04318e8c31d3';

/// How many rows need the user to do something.
///
/// Drives the Settings badge and the inbox banner, and deliberately counts only
/// failed and legacy rows — a queue of uploads waiting for signal is normal and
/// interrupting someone about it would train them to ignore the badge.
///
/// Copied from [uploadsNeedingAttention].
@ProviderFor(uploadsNeedingAttention)
final uploadsNeedingAttentionProvider = AutoDisposeProvider<int>.internal(
  uploadsNeedingAttention,
  name: r'uploadsNeedingAttentionProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$uploadsNeedingAttentionHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef UploadsNeedingAttentionRef = AutoDisposeProviderRef<int>;
String _$unreadableUploadsHash() => r'c0b49e4049a2c2a6a0369b32f9fe1a5d0fb22e6c';

/// Queued rows the app cannot decode at all.
///
/// Zero in every healthy install. Non-zero means corrupt rows are holding files
/// that nothing can act on — invisible storage, which is the failure mode this
/// whole screen exists to end.
///
/// Copied from [unreadableUploads].
@ProviderFor(unreadableUploads)
final unreadableUploadsProvider = AutoDisposeFutureProvider<int>.internal(
  unreadableUploads,
  name: r'unreadableUploadsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$unreadableUploadsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef UnreadableUploadsRef = AutoDisposeFutureProviderRef<int>;
String _$uploadQueueActionsHash() =>
    r'f9140447f7f540400ce2cb01419e8a6b057039de';

/// Actions the queue screen can take on a row.
///
/// Separate from [UploadQueueService], which owns the drain. This is the user
/// asking for something; that is the app deciding on its own. Keeping them
/// apart means a retry button cannot accidentally change drain policy.
///
/// Copied from [UploadQueueActions].
@ProviderFor(UploadQueueActions)
final uploadQueueActionsProvider =
    AutoDisposeNotifierProvider<UploadQueueActions, void>.internal(
      UploadQueueActions.new,
      name: r'uploadQueueActionsProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$uploadQueueActionsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$UploadQueueActions = AutoDisposeNotifier<void>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
