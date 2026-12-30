import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../auth/auth_provider.dart';
import '../database/cache_provider.dart';
import '../models/correspondent.dart';
import '../models/custom_field.dart';
import '../models/document_type.dart';
import '../models/saved_view.dart';
import '../models/storage_path.dart';
import '../models/tag.dart';
import '../models/workflow.dart';
import 'paperless_api.dart';

part 'api_providers.g.dart';

/// The account each list provider last held data for.
final _listOwners = Expando<String>();

/// Ties a keepAlive list to the signed-in account. Riverpod keeps the previous
/// value while a provider reloads and after it fails, so on another account the
/// list is emptied first. Returns whether this fetch has been overtaken, in
/// which case it must not write the cache.
bool Function() _forOneAccount<T>(Ref ref, T empty) {
  final account = ref.watch(
    authStateProvider.select((auth) => auth.valueOrNull?.accountId),
  );
  final owner = _listOwners[ref];
  if (owner != null && owner != account) {
    // ignore: deprecated_member_use
    (ref as FutureProviderRef<T>).state = AsyncData(empty);
  }
  if (account != null) _listOwners[ref] = account;
  var overtaken = false;
  ref.onDispose(() => overtaken = true);
  return () => overtaken;
}

@riverpod
PaperlessApi paperlessApi(Ref ref) {
  final dio = ref.watch(dioProvider);
  return PaperlessApi(dio);
}

/// All tags, keyed by ID for fast lookup.
@Riverpod(keepAlive: true)
Future<Map<int, Tag>> tags(Ref ref) async {
  final overtaken = _forOneAccount<Map<int, Tag>>(ref, <int, Tag>{});
  final api = ref.watch(paperlessApiProvider);
  final cache = ref.watch(cacheRepositoryProvider);
  try {
    final response = await api.getTags(pageSize: 10000);
    final result = {for (final tag in response.results) tag.id: tag};
    if (!overtaken()) await cache.cacheTags(result);
    return result;
  } catch (e) {
    final cached = await cache.getCachedTags();
    if (cached.isNotEmpty) return cached;
    rethrow;
  }
}

/// All correspondents, keyed by ID.
@Riverpod(keepAlive: true)
Future<Map<int, Correspondent>> correspondents(Ref ref) async {
  final overtaken = _forOneAccount<Map<int, Correspondent>>(ref, <int, Correspondent>{});
  final api = ref.watch(paperlessApiProvider);
  final cache = ref.watch(cacheRepositoryProvider);
  try {
    final response = await api.getCorrespondents(pageSize: 10000);
    final result = {for (final c in response.results) c.id: c};
    if (!overtaken()) await cache.cacheCorrespondents(result);
    return result;
  } catch (e) {
    final cached = await cache.getCachedCorrespondents();
    if (cached.isNotEmpty) return cached;
    rethrow;
  }
}

/// All document types, keyed by ID.
@Riverpod(keepAlive: true)
Future<Map<int, DocumentType>> documentTypes(Ref ref) async {
  final overtaken = _forOneAccount<Map<int, DocumentType>>(ref, <int, DocumentType>{});
  final api = ref.watch(paperlessApiProvider);
  final cache = ref.watch(cacheRepositoryProvider);
  try {
    final response = await api.getDocumentTypes(pageSize: 10000);
    final result = {for (final dt in response.results) dt.id: dt};
    if (!overtaken()) await cache.cacheDocumentTypes(result);
    return result;
  } catch (e) {
    final cached = await cache.getCachedDocumentTypes();
    if (cached.isNotEmpty) return cached;
    rethrow;
  }
}

/// All storage paths, keyed by ID.
@Riverpod(keepAlive: true)
Future<Map<int, StoragePath>> storagePaths(Ref ref) async {
  final overtaken = _forOneAccount<Map<int, StoragePath>>(ref, <int, StoragePath>{});
  final api = ref.watch(paperlessApiProvider);
  final cache = ref.watch(cacheRepositoryProvider);
  try {
    final response = await api.getStoragePaths(pageSize: 10000);
    final result = {for (final sp in response.results) sp.id: sp};
    if (!overtaken()) await cache.cacheStoragePaths(result);
    return result;
  } catch (e) {
    final cached = await cache.getCachedStoragePaths();
    if (cached.isNotEmpty) return cached;
    rethrow;
  }
}

/// All saved views.
@Riverpod(keepAlive: true)
Future<List<SavedView>> savedViews(Ref ref) async {
  final overtaken = _forOneAccount<List<SavedView>>(ref, <SavedView>[]);
  final api = ref.watch(paperlessApiProvider);
  final cache = ref.watch(cacheRepositoryProvider);
  try {
    final response = await api.getSavedViews(pageSize: 10000);
    final result = response.results;
    if (!overtaken()) await cache.cacheSavedViews(result);
    return result;
  } catch (e) {
    final cached = await cache.getCachedSavedViews();
    if (cached.isNotEmpty) return cached;
    rethrow;
  }
}

/// All custom fields, keyed by ID.
@Riverpod(keepAlive: true)
Future<Map<int, CustomField>> customFields(Ref ref) async {
  final overtaken = _forOneAccount<Map<int, CustomField>>(ref, <int, CustomField>{});
  final api = ref.watch(paperlessApiProvider);
  final cache = ref.watch(cacheRepositoryProvider);
  try {
    final response = await api.getCustomFields(pageSize: 10000);
    final result = {for (final cf in response.results) cf.id: cf};
    if (!overtaken()) await cache.cacheCustomFields(result);
    return result;
  } catch (e) {
    final cached = await cache.getCachedCustomFields();
    if (cached.isNotEmpty) return cached;
    rethrow;
  }
}

/// All workflows.
@Riverpod(keepAlive: true)
Future<List<Workflow>> workflows(Ref ref) async {
  final overtaken = _forOneAccount<List<Workflow>>(ref, <Workflow>[]);
  final api = ref.watch(paperlessApiProvider);
  final cache = ref.watch(cacheRepositoryProvider);
  try {
    final result = await api.getWorkflows();
    if (!overtaken()) await cache.cacheWorkflows(result);
    return result;
  } catch (e) {
    final cached = await cache.getCachedWorkflows();
    if (cached.isNotEmpty) return cached;
    rethrow;
  }
}
