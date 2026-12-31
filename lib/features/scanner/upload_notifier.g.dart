// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$uploadNotifierHash() => r'2bcc5ef9ec7d4ef70b04c2a843f0e31c76d9bd17';

/// Copied from Dart SDK
class _SystemHash {
  _SystemHash._();

  static int combine(int hash, int value) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + value);
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
    return hash ^ (hash >> 6);
  }

  static int finish(int hash) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    // ignore: parameter_assignments
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}

abstract class _$UploadNotifier extends BuildlessNotifier<UploadState> {
  late final Object upload;

  UploadState build(Object upload);
}

/// Sends one document. [upload] is an id only its own screen has, so uploads
/// that overlap cannot change each other's state.
///
/// Copied from [UploadNotifier].
@ProviderFor(UploadNotifier)
const uploadNotifierProvider = UploadNotifierFamily();

/// Sends one document. [upload] is an id only its own screen has, so uploads
/// that overlap cannot change each other's state.
///
/// Copied from [UploadNotifier].
class UploadNotifierFamily extends Family<UploadState> {
  /// Sends one document. [upload] is an id only its own screen has, so uploads
  /// that overlap cannot change each other's state.
  ///
  /// Copied from [UploadNotifier].
  const UploadNotifierFamily();

  /// Sends one document. [upload] is an id only its own screen has, so uploads
  /// that overlap cannot change each other's state.
  ///
  /// Copied from [UploadNotifier].
  UploadNotifierProvider call(Object upload) {
    return UploadNotifierProvider(upload);
  }

  @override
  UploadNotifierProvider getProviderOverride(
    covariant UploadNotifierProvider provider,
  ) {
    return call(provider.upload);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'uploadNotifierProvider';
}

/// Sends one document. [upload] is an id only its own screen has, so uploads
/// that overlap cannot change each other's state.
///
/// Copied from [UploadNotifier].
class UploadNotifierProvider
    extends NotifierProviderImpl<UploadNotifier, UploadState> {
  /// Sends one document. [upload] is an id only its own screen has, so uploads
  /// that overlap cannot change each other's state.
  ///
  /// Copied from [UploadNotifier].
  UploadNotifierProvider(Object upload)
    : this._internal(
        () => UploadNotifier()..upload = upload,
        from: uploadNotifierProvider,
        name: r'uploadNotifierProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$uploadNotifierHash,
        dependencies: UploadNotifierFamily._dependencies,
        allTransitiveDependencies:
            UploadNotifierFamily._allTransitiveDependencies,
        upload: upload,
      );

  UploadNotifierProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.upload,
  }) : super.internal();

  final Object upload;

  @override
  UploadState runNotifierBuild(covariant UploadNotifier notifier) {
    return notifier.build(upload);
  }

  @override
  Override overrideWith(UploadNotifier Function() create) {
    return ProviderOverride(
      origin: this,
      override: UploadNotifierProvider._internal(
        () => create()..upload = upload,
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        upload: upload,
      ),
    );
  }

  @override
  NotifierProviderElement<UploadNotifier, UploadState> createElement() {
    return _UploadNotifierProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is UploadNotifierProvider && other.upload == upload;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, upload.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin UploadNotifierRef on NotifierProviderRef<UploadState> {
  /// The parameter `upload` of this provider.
  Object get upload;
}

class _UploadNotifierProviderElement
    extends NotifierProviderElement<UploadNotifier, UploadState>
    with UploadNotifierRef {
  _UploadNotifierProviderElement(super.provider);

  @override
  Object get upload => (origin as UploadNotifierProvider).upload;
}

// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
