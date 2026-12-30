// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'api_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$paperlessApiHash() => r'c7a787cc2cad9ca5a0313cf25e55b69cb6d84b31';

/// See also [paperlessApi].
@ProviderFor(paperlessApi)
final paperlessApiProvider = AutoDisposeProvider<PaperlessApi>.internal(
  paperlessApi,
  name: r'paperlessApiProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$paperlessApiHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef PaperlessApiRef = AutoDisposeProviderRef<PaperlessApi>;
String _$tagsHash() => r'dd3d0169608dbbbed25f96dd944b7988b10f0e91';

/// All tags, keyed by ID for fast lookup.
///
/// Copied from [tags].
@ProviderFor(tags)
final tagsProvider = FutureProvider<Map<int, Tag>>.internal(
  tags,
  name: r'tagsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$tagsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef TagsRef = FutureProviderRef<Map<int, Tag>>;
String _$correspondentsHash() => r'13fb384293de11ac5fa8ba31e7cd17e8a3ee6e43';

/// All correspondents, keyed by ID.
///
/// Copied from [correspondents].
@ProviderFor(correspondents)
final correspondentsProvider = FutureProvider<Map<int, Correspondent>>.internal(
  correspondents,
  name: r'correspondentsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$correspondentsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef CorrespondentsRef = FutureProviderRef<Map<int, Correspondent>>;
String _$documentTypesHash() => r'c289aab06108a3d0ea710b0acc578c6fed0347e6';

/// All document types, keyed by ID.
///
/// Copied from [documentTypes].
@ProviderFor(documentTypes)
final documentTypesProvider = FutureProvider<Map<int, DocumentType>>.internal(
  documentTypes,
  name: r'documentTypesProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$documentTypesHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef DocumentTypesRef = FutureProviderRef<Map<int, DocumentType>>;
String _$storagePathsHash() => r'bb4c78ddce5efdabb776f1f1eeea6f441118cba4';

/// All storage paths, keyed by ID.
///
/// Copied from [storagePaths].
@ProviderFor(storagePaths)
final storagePathsProvider = FutureProvider<Map<int, StoragePath>>.internal(
  storagePaths,
  name: r'storagePathsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$storagePathsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef StoragePathsRef = FutureProviderRef<Map<int, StoragePath>>;
String _$savedViewsHash() => r'dd29c5049386c2aa4af8617a342534b83cebc330';

/// All saved views.
///
/// Copied from [savedViews].
@ProviderFor(savedViews)
final savedViewsProvider = FutureProvider<List<SavedView>>.internal(
  savedViews,
  name: r'savedViewsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$savedViewsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef SavedViewsRef = FutureProviderRef<List<SavedView>>;
String _$customFieldsHash() => r'fb686d8fe4ebf99aeb587f5845a2316f0109ec45';

/// All custom fields, keyed by ID.
///
/// Copied from [customFields].
@ProviderFor(customFields)
final customFieldsProvider = FutureProvider<Map<int, CustomField>>.internal(
  customFields,
  name: r'customFieldsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$customFieldsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef CustomFieldsRef = FutureProviderRef<Map<int, CustomField>>;
String _$workflowsHash() => r'ca3d8d1b8f3c57a7c5c694017968667dd5a8279d';

/// All workflows.
///
/// Copied from [workflows].
@ProviderFor(workflows)
final workflowsProvider = FutureProvider<List<Workflow>>.internal(
  workflows,
  name: r'workflowsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$workflowsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef WorkflowsRef = FutureProviderRef<List<Workflow>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
