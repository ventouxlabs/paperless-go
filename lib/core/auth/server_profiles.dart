import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../l10n/l10n.dart';
import '../api/api_error_mapper.dart';
import '../settings/public_share_url.dart';
import 'auth_provider.dart';
import 'auth_service.dart';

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

  String? get publicShareUrl =>
      profiles.isEmpty ? standaloneShareUrl : activeProfile?.publicShareUrl;

  const ServerProfilesState({
    this.profiles = const [],
    this.activeIndex = 0,
    this.standaloneShareUrl,
    this.loaded = true,
    this.loadFailed = false,
  });

  ServerProfile? get activeProfile =>
      profiles.isNotEmpty && activeIndex < profiles.length
          ? profiles[activeIndex]
          : null;
}

@Riverpod(keepAlive: true)
class ServerProfilesNotifier extends _$ServerProfilesNotifier {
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

  Future<void> _save(ServerProfilesState next) async {
    final storage = ref.read(secureStorageProvider);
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

  // Checks the next server before touching the session or the storage, so a
  // failed switch leaves the user signed in where they were. Returns the
  // message to show when it failed.
  //
  // Never publish a different profile's share URL while the old API is
  // active: the state stays unloaded until the auth listener reloads the
  // verified profile.
  Future<String?> _activate(ServerProfilesState next) async {
    final before = state;
    final pending = ServerProfilesState(
      profiles: before.profiles,
      activeIndex: before.activeIndex,
      loaded: false,
    );
    state = pending;
    final profile = next.activeProfile;
    if (profile != null) {
      try {
        await ref
            .read(authServiceProvider)
            .verifyToken(profile.serverUrl, profile.token);
      } catch (e) {
        // Signed out meanwhile: nothing left to switch.
        if (!identical(state, pending)) return null;
        state = before;
        return deviceStrings().settingsProfileSwitchFailed(
          profile.name.isEmpty ? profile.serverUrl : profile.name,
          e is AuthException ? e.message : friendlyApiMessage(e),
        );
      }
      if (!identical(state, pending)) return null;
    }
    try {
      await _save(next);
      if (!identical(state, pending)) return null;
      final auth = ref.read(authStateProvider.notifier);
      if (profile == null) {
        await auth.logout();
      } else {
        await auth.switchSession(profile.serverUrl, profile.token);
      }
    } catch (e) {
      // Storage may be partially updated. Block sharing until reloaded.
      if (identical(state, pending)) {
        state = const ServerProfilesState(loaded: false, loadFailed: true);
      }
      return friendlyApiMessage(e);
    }
    return null;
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
    if (wasActive) return _activate(next);
    state = next;
    await _save(next);
    return null;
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
