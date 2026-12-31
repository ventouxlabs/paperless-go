import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../api/api_error_mapper.dart';
import '../api/dio_client.dart';
import '../../l10n/l10n.dart';
import 'secure_storage.dart';

/// Outcome of an unauthenticated reachability probe.
typedef ConnectionProbe = ({bool ok, String? reason});

String ssoRedirectUrl(String packageName) => '$packageName:/oidc-callback';
const ssoFallbackScopes = ['openid', 'profile', 'email'];
const _headless = 'api/auth/headless';

/// Checks the API version, then the credentials, and answers in JSON on every
/// Paperless-ngx version. `api/` does not: since 2.15.0 it redirects to an
/// HTML page, which refuses the app's Accept header whatever the version.
const _versionProbe = 'api/statistics/';

/// An OpenID Connect provider Paperless can log in with from an app.
class SsoProvider {
  final String id;
  final String name;
  final String clientId;
  final String openidConfigurationUrl;

  const SsoProvider({
    required this.id,
    required this.name,
    required this.clientId,
    required this.openidConfigurationUrl,
  });
}

/// Runs the browser login and returns the provider's `id_token`, or null
/// when the user closed the browser.
typedef SsoAuthorize = Future<String?> Function({
  required String clientId,
  required String discoveryUrl,
  required List<String> scopes,
});

Future<String?> appAuthAuthorize({
  required String clientId,
  required String discoveryUrl,
  required List<String> scopes,
}) async {
  try {
    final response = await const FlutterAppAuth().authorizeAndExchangeCode(
      AuthorizationTokenRequest(
        clientId,
        ssoRedirectUrl((await PackageInfo.fromPlatform()).packageName),
        discoveryUrl: discoveryUrl,
        scopes: scopes,
      ),
    );
    final idToken = response.idToken;
    if (idToken == null || idToken.trim().isEmpty) {
      throw AuthException(deviceStrings().loginSsoFailed);
    }
    return idToken;
  } on FlutterAppAuthUserCancelledException {
    return null;
  } on PlatformException {
    throw AuthException(deviceStrings().loginSsoFailed);
  }
}

class AuthService {
  final SecureStorageService _storage;
  final Dio Function(String serverUrl) _dioFactory;
  final SsoAuthorize _ssoAuthorize;
  final AppLocalizations Function() _strings;

  AuthService({
    SecureStorageService? storage,
    Dio Function(String serverUrl)? dioFactory,
    SsoAuthorize? ssoAuthorize,
    AppLocalizations Function()? strings,
  })  : _storage = storage ?? SecureStorageService(),
        _dioFactory = dioFactory ?? DioClient.createUnauthenticated,
        _ssoAuthorize = ssoAuthorize ?? appAuthAuthorize,
        _strings = strings ?? deviceStrings;

  /// Login with username/password, returns the API token.
  Future<String> loginWithCredentials(String serverUrl, String username, String password) async {
    final token = await requestToken(serverUrl, username, password);
    await saveSession(serverUrl, token);
    await _storage.saveUsername(username);
    return token;
  }

  /// Asks the server for the API token of [username]. Saves nothing.
  Future<String> requestToken(String serverUrl, String username, String password) async {
    final dio = _dioFactory(serverUrl);
    try {
      final response = await dio.post(
        'api/token/',
        data: {'username': username, 'password': password},
      );
      final token = response.data['token'] as String?;
      if (token == null) throw AuthException(_strings().loginNoToken);
      return token;
    } on DioException catch (e) {
      if (e.response?.statusCode == 400 || e.response?.statusCode == 401) {
        throw AuthException(_strings().loginInvalidCredentials);
      }
      throw await _connectionFailure(serverUrl, e);
    }
  }

  /// OIDC providers that support the headless app login. Empty when the
  /// server has none or predates Paperless-ngx 3.0.
  Future<List<SsoProvider>> fetchSsoProviders(String serverUrl) async {
    try {
      final response = await _dioFactory(serverUrl).get('$_headless/app/v1/config');
      final providers = switch (response.data) {
        {'data': {'socialaccount': {'providers': final List list}}} => list,
        _ => const [],
      };
      return [
        for (final p in providers)
          if (p
              case {
                'id': final String id,
                'name': final String name,
                'client_id': final String clientId,
                'openid_configuration_url': final String url,
                'flows': final List flows,
              } when flows.contains('provider_token'))
            SsoProvider(
              id: id,
              name: name,
              clientId: clientId,
              openidConfigurationUrl: url,
            ),
      ];
    } on DioException {
      return const [];
    }
  }

  /// Browser login through [provider]. Returns the API token, or null when
  /// the user closed the browser. [appClientId] is a separate public client
  /// trusted by the Paperless client, as in a Dex cross-client setup.
  Future<String?> loginWithSso(
    String serverUrl,
    SsoProvider provider, {
    String? appClientId,
  }) async {
    final token = await requestSsoToken(
      serverUrl,
      provider,
      appClientId: appClientId,
    );
    if (token != null) await saveSession(serverUrl, token);
    return token;
  }

  /// [loginWithSso] without saving anything.
  Future<String?> requestSsoToken(
    String serverUrl,
    SsoProvider provider, {
    String? appClientId,
  }) async {
    final dio = _dioFactory(serverUrl);
    final scopes = await _fetchSsoScopes(dio, serverUrl, provider.id);
    final crossClient = appClientId != null && appClientId.isNotEmpty;
    final idToken = await _ssoAuthorize(
      clientId: crossClient ? appClientId : provider.clientId,
      discoveryUrl: provider.openidConfigurationUrl,
      scopes: [
        ...scopes,
        if (crossClient) 'audience:server:client_id:${provider.clientId}',
      ],
    );
    if (idToken == null) return null;

    final Response<dynamic> response;
    try {
      response = await dio.post(
        '$_headless/app/v1/auth/provider/token',
        data: {
          'provider': provider.id,
          'process': 'login',
          'token': {'client_id': provider.clientId, 'id_token': idToken},
        },
        options: Options(validateStatus: (_) => true),
      );
    } on DioException catch (e) {
      throw AuthException(_describeConnectionError(e));
    }

    final token = switch (response.data) {
      {'meta': {'access_token': final String t}} => t,
      _ => null,
    };
    if (response.statusCode == 200 && token != null && token.trim().isNotEmpty) {
      return token;
    }
    final l10n = _strings();
    throw AuthException(switch (response.statusCode) {
      401 when _isPendingMfa(response.data) => l10n.loginSsoTwoFactor,
      401 || 403 || 409 => l10n.loginSsoNotAllowed,
      400 => l10n.loginSsoClientMismatch,
      200 => l10n.loginNoToken,
      final status => l10n.loginHttpStatus('$status'),
    });
  }

  static bool _isPendingMfa(Object? data) => switch (data) {
        {'data': {'flows': final List flows}} => flows.any(
            (f) => f is Map && f['id'] == 'mfa_authenticate' && f['is_pending'] == true,
          ),
        _ => false,
      };

  /// The scope Paperless asks the provider for, read from the redirect
  /// Paperless's own web login would start, so claims such as groups match.
  static Future<List<String>> _fetchSsoScopes(
    Dio dio,
    String serverUrl,
    String providerId,
  ) async {
    try {
      final page = await dio.get<String>(
        'accounts/login/',
        options: Options(
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
        ),
      );
      final csrf = _csrfCookie(page.headers);
      if (csrf == null) return ssoFallbackScopes;
      final redirect = await dio.post(
        '$_headless/browser/v1/auth/provider/redirect',
        data: {
          'provider': providerId,
          'callback_url': serverUrl,
          'process': 'login',
          'csrfmiddlewaretoken': csrf.value,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          followRedirects: false,
          validateStatus: (_) => true,
          headers: {
            'X-CSRFToken': csrf.value,
            'Cookie': '${csrf.name}=${csrf.value}',
            'Referer': '$serverUrl/',
          },
        ),
      );
      final location = redirect.headers.value('location');
      final scope = location == null
          ? null
          : Uri.tryParse(location)?.queryParameters['scope'];
      final scopes = scope?.split(' ').where((s) => s.isNotEmpty).toList();
      return scopes == null || scopes.isEmpty ? ssoFallbackScopes : scopes;
    } on DioException {
      return ssoFallbackScopes;
    }
  }

  static ({String name, String value})? _csrfCookie(Headers headers) {
    for (final cookie in headers['set-cookie'] ?? const <String>[]) {
      final pair = cookie.split(';').first;
      final eq = pair.indexOf('=');
      if (eq <= 0) continue;
      final name = pair.substring(0, eq).trim();
      if (name.endsWith('csrftoken')) {
        return (name: name, value: pair.substring(eq + 1).trim());
      }
    }
    return null;
  }

  /// Login with a pre-existing API token.
  Future<void> loginWithToken(String serverUrl, String token) async {
    await verifyToken(serverUrl, token);
    await saveSession(serverUrl, token);
  }

  /// The old token goes first, so that a write that fails or is cut short
  /// leaves no token next to another server's address.
  Future<void> saveSession(String serverUrl, String token) async {
    await _storage.deleteApiToken();
    await _storage.saveServerUrl(serverUrl);
    await _storage.saveApiToken(token);
  }

  /// Throws an [AuthException] unless [serverUrl] accepts [token]. Saves
  /// nothing. [cancelToken] ends the request and its retries.
  Future<void> verifyToken(
    String serverUrl,
    String token, {
    CancelToken? cancelToken,
  }) async {
    final dio = DioClient.create(serverUrl, token);
    try {
      await dio.get(_versionProbe, cancelToken: cancelToken);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        throw AuthException(_strings().loginInvalidToken);
      }
      throw await _connectionFailure(serverUrl, e);
    }
  }

  Future<AuthException> _connectionFailure(
    String serverUrl,
    DioException e,
  ) async {
    final mismatch = await _versionMismatch(serverUrl, e.response);
    return AuthException(
      mismatch?.message(_strings()) ?? _describeConnectionError(e),
    );
  }

  /// [apiVersionMismatch], asking the server again when its answer does not
  /// say which side is behind.
  ///
  /// The second request asks for API version 1 without credentials. Every
  /// Paperless-ngx too old for the app accepts it, and a server that dropped
  /// the app's version dropped 1 long before.
  Future<ApiVersionMismatch?> _versionMismatch(
    String serverUrl,
    Response<dynamic>? refused,
  ) async {
    final mismatch = apiVersionMismatch(refused);
    if (mismatch != ApiVersionMismatch.unknown) return mismatch;
    try {
      final response = await _dioFactory(serverUrl).get(
        _versionProbe,
        options: Options(
          headers: {'Accept': 'application/json; version=1'},
          validateStatus: (_) => true,
        ),
      );
      if (apiVersionMismatch(response) != null) {
        return ApiVersionMismatch.appTooOld;
      }
      // Anything else, such as a proxy's page, says nothing about versions.
      if (const [200, 401, 403].contains(response.statusCode) &&
          response.data is Map) {
        return ApiVersionMismatch.serverTooOld;
      }
    } on DioException {
      // Still unknown.
    }
    return mismatch;
  }

  String _describeConnectionError(DioException e) {
    final l10n = _strings();
    final status = e.response?.statusCode;
    if (status != null) return l10n.loginHttpStatus('$status');
    return friendlyApiMessage(
      e,
      fallback: l10n.loginConnectionFailed,
      strings: l10n,
    );
  }

  /// Test connection to server (unauthenticated).
  Future<ConnectionProbe> testConnection(String serverUrl) async {
    // Reject an empty/missing host before ever building a Dio instance: an
    // empty host (e.g. the default 'https://' field, or 'https://:8000')
    // makes DioClient's BaseOptions.baseUrl setter throw an ArgumentError,
    // which — unlike DioException — must not be caught here.
    final host = Uri.tryParse(serverUrl)?.host;
    if (host == null || host.isEmpty) {
      return (ok: false, reason: _strings().loginServerUrlInvalid);
    }
    try {
      final dio = _dioFactory(serverUrl);
      var response = await dio.get(
        _versionProbe,
        options: Options(
          followRedirects: false,
          validateStatus: (_) => true,
        ),
      );
      final status = response.statusCode ?? 0;
      if (status >= 300 && status < 400) {
        // The server is reachable either way: some answer an anonymous request
        // with a login page. Follow only to learn whether the target refuses
        // the API version. This client has no credentials to pass on.
        try {
          response = await dio.get(
            _versionProbe,
            options: Options(validateStatus: (_) => true),
          );
        } on DioException {
          return (ok: true, reason: null);
        }
      }
      final mismatch = await _versionMismatch(serverUrl, response);
      if (mismatch != null) {
        return (ok: false, reason: mismatch.message(_strings()));
      }
      return (ok: true, reason: null);
    } on DioException catch (e) {
      return (ok: false, reason: _describeConnectionError(e));
    }
  }

  /// Check if we have saved credentials.
  Future<bool> isAuthenticated() async {
    final token = await _storage.getApiToken();
    final url = await _storage.getServerUrl();
    return token != null && url != null;
  }

  Future<({String serverUrl, String token})?> getSavedCredentials() async {
    final token = await _storage.getApiToken();
    final url = await _storage.getServerUrl();
    if (token != null && url != null) {
      return (serverUrl: url, token: token);
    }
    return null;
  }

  Future<void> logout() => _storage.clearAll();
}

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}
