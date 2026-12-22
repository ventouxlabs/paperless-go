// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'share_link_dialog.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$shareLinkClockHash() => r'f5145305f11d8ff4bf245511f545f08a23600bd2';

/// The current time for share link expiry, so that tests can fix it.
///
/// Copied from [shareLinkClock].
@ProviderFor(shareLinkClock)
final shareLinkClockProvider =
    AutoDisposeProvider<DateTime Function()>.internal(
      shareLinkClock,
      name: r'shareLinkClockProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$shareLinkClockHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ShareLinkClockRef = AutoDisposeProviderRef<DateTime Function()>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
