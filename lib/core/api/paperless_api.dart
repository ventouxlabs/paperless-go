import 'dart:io';
import 'package:dio/dio.dart';
import 'dio_client.dart';
import 'download_file_type.dart';
import '../models/ai_suggestions.dart';
import '../models/api_response.dart';
import '../models/correspondent.dart';
import '../models/custom_field.dart';
import '../models/document.dart';
import '../models/document_type.dart';
import '../models/note.dart';
import '../models/saved_view.dart';
import '../models/workflow.dart';
import '../models/storage_path.dart';
import '../models/share_link_options.dart';
import '../models/tag.dart';

part 'paperless_api/ai_api.dart';
part 'paperless_api/correspondents_api.dart';
part 'paperless_api/custom_fields_api.dart';
part 'paperless_api/document_types_api.dart';
part 'paperless_api/documents_api.dart';
part 'paperless_api/notes_api.dart';
part 'paperless_api/saved_views_api.dart';
part 'paperless_api/search_api.dart';
part 'paperless_api/server_api.dart';
part 'paperless_api/share_links_api.dart';
part 'paperless_api/storage_paths_api.dart';
part 'paperless_api/tags_api.dart';
part 'paperless_api/tasks_api.dart';
part 'paperless_api/trash_api.dart';
part 'paperless_api/workflows_api.dart';

/// State shared by the per-resource mixins in `paperless_api/`.
///
/// The mixins are `part` files so that [_dio] stays private to this library,
/// and are mixins rather than extensions so that test fakes can override them.
abstract class _PaperlessApiBase {
  final Dio _dio;

  _PaperlessApiBase(this._dio);
}

/// The Paperless-ngx REST client. Each resource lives in its own mixin.
class PaperlessApi extends _PaperlessApiBase
    with
        _DocumentsApi,
        _NotesApi,
        _TagsApi,
        _CorrespondentsApi,
        _DocumentTypesApi,
        _StoragePathsApi,
        _SavedViewsApi,
        _CustomFieldsApi,
        _WorkflowsApi,
        _TrashApi,
        _ShareLinksApi,
        _SearchApi,
        _TasksApi,
        _AiApi,
        _ServerApi {
  PaperlessApi(super.dio);

  static const aiSuggestionsReceiveTimeout = Duration(seconds: 150);

  static const nativeChatMaximumQuestionLength = 4000;
  static const nativeChatReceiveTimeout = Duration(seconds: 300);

  /// Auth token for image requests.
  String get authToken => _dio.options.headers['Authorization'] as String? ?? '';

  /// Base URL for building full share link URLs.
  String get baseUrl => _dio.options.baseUrl;
}
