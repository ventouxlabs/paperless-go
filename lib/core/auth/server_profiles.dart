import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../l10n/l10n.dart';
import '../api/api_error_mapper.dart';
import '../settings/public_share_url.dart';
import 'account_key.dart';
import 'auth_provider.dart';
import 'auth_service.dart';
import 'secure_storage.dart';

part 'server_profiles.g.dart';

class ServerProfile {
  final String name;
  final String serverUrl;
  final String token;
  final String? publicShareUrl;

  const ServerProfile({
    required this.name,
    required this.serverUrl,
    required this.token,
    this.publicShareUrl,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'serverUrl': serverUrl,
        'token': token,
        if (publicShareUrl != null) 'publicShareUrl': publicShareUrl,
      };

  factory ServerProfile.fromJson(Map<String, dynamic> json) => ServerProfile(
        name: json['name'] as String? ?? '',
        serverUrl: json['serverUrl'] as String? ?? '',
        token: json['token'] as String? ?? '',
        publicShareUrl: json['publicShareUrl'] as String?,
      );
}

class ServerProfilesState {
  final List<ServerProfile> profiles;
  final int activeIndex;
  final String? standaloneShareUrl;
  final bool loaded;
  final bool loadFailed;

  /// A switch waits for the other server, and
  /// [ServerProfilesNotifier.cancelSwitch] can still stop it.
  final bool canCancel;

  String? get publicShareUrl =>
      profiles.isEmpty ? standaloneShareUrl : activeProfile?.publicShareUrl;

  const ServerProfilesState({
    this.profiles = const [],
    this.activeIndex = 0,
    this.standaloneShareUrl,
    this.loaded = true,
    this.loadFailed = false,
    this.canCancel = false,
  });

  ServerProfile? get activeProfile =>
      profiles.isNotEmpty && activeIndex < profiles.length
          ? profiles[activeIndex]
          : null;
}

@Riverpod(keepAlive: true)
class ServerProfilesNotifier extends _$ServerProfilesNotifier {
  CancelToken? _switching;

  @override
  ServerProfilesState build() {
    // Reload after login, profile switch or logout (which clears storage).
    final auth = ref.watch(authStateProvider).valueOrNull;
    if (auth != null && auth.isAuthenticated) {
      var disposed = false;
      ref.onDispose(() => disposed = true);
      _loadProfiles(auth, () => disposed);
    }
    return const ServerProfilesState(loaded: false);
  }

  Future<void> _loadProfiles(AuthStatus auth, bool Function() disposed) async {
    final storage = ref.read(secureStorageProvider);
    try {
      final json = await storage.getServerProfiles();
      final activeIdx = await storage.getActiveProfileIndex();
      final list = json == null || json.isEmpty
          ? <ServerProfile>[]
          : (jsonDecode(json) as List<dynamic>)
              .map((e) => ServerProfile.fromJson(e as Map<String, dynamic>))
              .toList();
      final standalone =
          list.isEmpty ? await storage.getStandaloneShareUrl() : null;
      if (disposed()) return;
      final next = ServerProfilesState(
        profiles: list,
        activeIndex: activeIdx.clamp(0, list.isEmpty ? 0 : list.length - 1),
        standaloneShareUrl: standalone,
      );
      final profile = next.activeProfile;
      if (profile != null &&
          (profile.serverUrl != auth.serverUrl || profile.token != auth.token)) {
        throw StateError('Active profile does not match this session');
      }
      state = next;
    } catch (_) {
      if (!disposed()) {
        state = const ServerProfilesState(loaded: false, loadFailed: true);
      }
    }
  }

  Future<void> setPublicShareUrl(
    String input,
    ServerProfilesState editing,
  ) async {
    if (!identical(state, editing) || !state.loaded) {
      throw StateError('Profile changed');
    }
    final url = normalizePublicShareUrl(input);
    final storage = ref.read(secureStorageProvider);
    final profile = state.activeProfile;
    final ServerProfilesState next;
    if (profile == null) {
      next = ServerProfilesState(standaloneShareUrl: url);
      await storage.saveStandaloneShareUrl(url);
    } else {
      final profiles = [...state.profiles];
      profiles[state.activeIndex] = ServerProfile(
        name: profile.name,
        serverUrl: profile.serverUrl,
        token: profile.token,
        publicShareUrl: url,
      );
      next = ServerProfilesState(
        profiles: profiles,
        activeIndex: state.activeIndex,
      );
      await storage.saveServerProfiles(jsonEncode(profiles));
    }
    if (identical(state, editing)) state = next;
  }

  Future<void> _save(ServerProfilesState next) =>
      _write(ref.read(secureStorageProvider), next);

  static Future<void> _write(
    SecureStorageService storage,
    ServerProfilesState next,
  ) async {
    final json = jsonEncode(next.profiles);
    await storage.saveServerProfiles(json);
    await storage.saveActiveProfileIndex(next.activeIndex);
  }

  /// Add current session as a profile.
  Future<void> addCurrentAsProfile(String name) async {
    if (!state.loaded) return;
    final authStatus = ref.read(authStateProvider).valueOrNull;
    if (authStatus == null || !authStatus.isAuthenticated) return;

    final profile = ServerProfile(
      name: name,
      serverUrl: authStatus.serverUrl!,
      token: authStatus.token!,
      publicShareUrl: state.publicShareUrl,
    );

    final profiles = [...state.profiles, profile];
    state = ServerProfilesState(
      profiles: profiles,
      activeIndex: profiles.length - 1,
    );
    await _save(state);
  }

  /// Add a profile directly.
  Future<void> addProfile(ServerProfile profile) async {
    if (!state.loaded) return;
    final profiles = [...state.profiles, profile];
    state = ServerProfilesState(
      profiles: profiles,
      activeIndex: state.activeIndex,
    );
    await _save(state);
  }

  /// Saves a server whose [token] the caller has just obtained or verified,
  /// and switches to it. The current server is saved as a profile first if it
  /// is not one yet, so it can be switched back to.
  ///
  /// Goes through the same steps as [switchToProfile]: nothing is saved and the
  /// session stays as it is when this returns a message.
  Future<String?> addServer({
    required String name,
    required String serverUrl,
    required String token,
  }) async {
    final auth = ref.read(authStateProvider).valueOrNull;
    if (!state.loaded || auth == null || !auth.isAuthenticated) {
      return friendlyApiMessage(StateError('Profiles are not loaded'));
    }
    final profiles = [...state.profiles];
    if (profiles.isEmpty) {
      profiles.add(ServerProfile(
        name: Uri.tryParse(auth.serverUrl!)?.host ?? '',
        serverUrl: auth.serverUrl!,
        token: auth.token!,
        publicShareUrl: state.publicShareUrl,
      ));
    }
    var index = profiles.indexWhere(
      (p) => p.serverUrl == serverUrl && p.token == token,
    );
    if (index < 0) {
      index = profiles.length;
      profiles.add(
        ServerProfile(name: name, serverUrl: serverUrl, token: token),
      );
    }
    return _activate(
      ServerProfilesState(profiles: profiles, activeIndex: index),
    );
  }

  // Checks the next server before touching the session or the storage, so a
  // failed switch leaves the user signed in where they were. Returns the
  // message to show when it failed; null also when the user cancelled.
  //
  // Never publish a different profile's share URL while the old API is
  // active: the state stays unloaded until the auth listener reloads the
  // verified profile.
  Future<String?> _activate(ServerProfilesState next) async {
    final before = state;
    final profile = next.activeProfile;
    final auth = ref.read(authStateProvider.notifier);
    final since = auth.signOuts;
    ServerProfilesState waiting({required bool canCancel}) =>
        ServerProfilesState(
          profiles: before.profiles,
          activeIndex: before.activeIndex,
          loaded: false,
          canCancel: canCancel,
        );
    String failed(Object e) => deviceStrings().settingsProfileSwitchFailed(
          profile!.name.isEmpty ? profile.serverUrl : profile.name,
          e is AuthException ? e.message : friendlyApiMessage(e),
        );
    var pending = waiting(canCancel: profile != null);
    state = pending;
    if (profile != null) {
      final cancel = _switching = CancelToken();
      Object? error;
      try {
        // An unreachable server takes about a minute with the retries. Do not
        // make the user who cancels wait for the request to wind down either.
        await Future.any<void>([
          ref.read(authServiceProvider).verifyToken(
                profile.serverUrl,
                profile.token,
                cancelToken: cancel,
              ),
          cancel.whenCancel,
        ]);
      } catch (e) {
        error = e;
      }
      // Signed out meanwhile: nothing left to switch.
      if (!identical(state, pending)) return null;
      // Also when the server accepted at the same moment.
      if (cancel.isCancelled || error != null) {
        state = before;
        return cancel.isCancelled ? null : failed(error!);
      }
      // From here the switch is being saved and runs to its end.
      state = pending = waiting(canCancel: false);
    }
    if (profile == null) {
      try {
        await auth.write(since, () => _save(next));
        if (!identical(state, pending)) return null;
        await ref.read(authStateProvider.notifier).logout();
      } catch (e) {
        // Storage may be partially updated. Block sharing until reloaded.
        if (identical(state, pending)) {
          state = const ServerProfilesState(loaded: false, loadFailed: true);
        }
        return friendlyApiMessage(e);
      }
      return null;
    }
    final storage = ref.read(secureStorageProvider);
    try {
      await auth.write(since, () => _save(next));
    } catch (e) {
      if (!identical(state, pending)) return null;
      try {
        await auth.write(since, () => _write(storage, before));
        if (identical(state, pending)) state = before;
      } catch (_) {
        // Storage may be partially updated. Block sharing until reloaded.
        if (identical(state, pending)) {
          state = const ServerProfilesState(loaded: false, loadFailed: true);
        }
      }
      return failed(e);
    }
    if (!identical(state, pending)) return null;
    try {
      // Whatever session it ends with makes [build] load the profiles again.
      await ref.read(authStateProvider.notifier).switchSession(
            profile.serverUrl,
            profile.token,
            undo: () => auth.write(since, () => _write(storage, before)),
          );
    } catch (e) {
      return failed(e);
    }
    return null;
  }

  /// Stops a switch, or the removal of the active profile, that still waits for
  /// the other server. Does nothing once that server has answered.
  void cancelSwitch() {
    if (state.canCancel) _switching?.cancel();
  }

  /// Switch to a different profile and re-authenticate.
  Future<String?> switchToProfile(int index) async {
    if (!state.loaded) return null;
    if (index < 0 || index >= state.profiles.length) return null;
    return _activate(ServerProfilesState(
      profiles: state.profiles,
      activeIndex: index,
    ));
  }

  /// Remove a profile.
  Future<String?> removeProfile(int index) async {
    if (!state.loaded) return null;
    if (index < 0 || index >= state.profiles.length) return null;

    final wasActive = index == state.activeIndex;
    final profiles = [...state.profiles]..removeAt(index);
    var activeIdx = state.activeIndex;
    if (index < activeIdx) activeIdx--;
    if (activeIdx >= profiles.length && profiles.isNotEmpty) {
      activeIdx = profiles.length - 1;
    }

    final next = ServerProfilesState(
      profiles: profiles,
      activeIndex: activeIdx,
    );
    final removed = state.profiles[index];
    final storage = ref.read(secureStorageProvider);
    String? error;
    if (wasActive) {
      error = await _activate(next);
    } else {
      state = next;
      await _save(next);
    }
    // Only once it is really gone, and no other profile is the same account.
    final stored = await storage.getServerProfiles();
    final kept = stored == null || stored.isEmpty
        ? const <dynamic>[]
        : jsonDecode(stored) as List<dynamic>;
    final account = accountKey(removed.serverUrl, removed.token);
    if (error == null &&
        !kept.any((e) {
          final p = ServerProfile.fromJson(e as Map<String, dynamic>);
          return accountKey(p.serverUrl, p.token) == account;
        })) {
      await storage.deleteAiChatSettings(account);
    }
    return error;
  }

  /// Update a profile name.
  Future<void> renameProfile(int index, String newName) async {
    if (index < 0 || index >= state.profiles.length) return;

    final profiles = [...state.profiles];
    final old = profiles[index];
    profiles[index] = ServerProfile(
      name: newName,
      serverUrl: old.serverUrl,
      token: old.token,
      publicShareUrl: old.publicShareUrl,
    );

    state = ServerProfilesState(
      profiles: profiles,
      activeIndex: state.activeIndex,
    );
    await _save(state);
  }
}
