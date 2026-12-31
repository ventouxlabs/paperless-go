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
String _$tagsHash() => r'bf70704a0d8cc979b46f00af41bd0d3ee79dc2b5';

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
String _$correspondentsHash() => r'b20ddfb9282b49a05bc553d873a4932a21506c57';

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
String _$documentTypesHash() => r'79153603eae021168bad7e4ed4d772ca70046484';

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
String _$storagePathsHash() => r'29aed574d93c1a81f4c8a9d46996641522194c8b';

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
String _$savedViewsHash() => r'dbb5b1e8cd487a703ddf5e842854ef411cc061b2';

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
String _$customFieldsHash() => r'83a7d35f5801a0a3bab9992881801f6b1987ed49';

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
String _$workflowsHash() => r'436e65aa0b0bf8932ca3969beea1ba2fe857f8d7';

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
