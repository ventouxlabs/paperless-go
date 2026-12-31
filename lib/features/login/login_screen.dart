import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/server_profiles.dart';
import '../../core/design_tokens.dart';
import '../../core/api/api_error_mapper.dart';
import '../../core/services/user_trust_store.dart';
import '../../l10n/l10n.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.addServer = false});

  /// Adds a second server to a signed-in app instead of signing in: the current
  /// session stays until the new server has accepted the credentials.
  final bool addServer;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _serverUrlController = TextEditingController(text: 'https://');
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _tokenController = TextEditingController();
  final _appClientIdController = TextEditingController();
  final _profileNameController = TextEditingController();

  List<SsoProvider> _ssoProviders = const [];
  bool _useTokenLogin = false;
  bool _obscurePassword = true;
  bool _testing = false;
  bool? _connectionOk;
  String? _connectionReason;
  Timer? _autoTest;
  int _probeGeneration = 0;
  bool _submitting = false;

  /// Set while an added server is being checked, to cancel on leaving.
  ServerProfilesNotifier? _adding;

  @override
  void dispose() {
    _adding?.cancelSwitch();
    _autoTest?.cancel();
    _serverUrlController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _tokenController.dispose();
    _appClientIdController.dispose();
    _profileNameController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    _autoTest?.cancel();
    final generation = ++_probeGeneration;
    bool current() => mounted && generation == _probeGeneration;
    final url = _normalizeUrl(_serverUrlController.text.trim());
    if (url.isEmpty || url.startsWith('http://')) {
      setState(() {
        _connectionOk = false;
        _connectionReason = null;
        _ssoProviders = const [];
      });
      return;
    }

    setState(() {
      _testing = true;
      _connectionOk = null;
      _connectionReason = null;
      _ssoProviders = const [];
    });
    try {
      await UserTrustStore.refresh();
      if (!current()) return;
      final authService = ref.read(authServiceProvider);
      final probe = await authService.testConnection(url);
      if (!current()) return;
      setState(() {
        _connectionOk = probe.ok;
        _connectionReason = probe.reason;
        _testing = false;
      });
      if (!probe.ok) return;
      final providers = await authService.fetchSsoProviders(url);
      if (current()) {
        setState(() => _ssoProviders = providers);
      }
    } finally {
      if (current()) {
        setState(() => _testing = false);
      }
    }
  }

  /// Checks the server once typing pauses, so the SSO button can appear
  /// without the user finding the test icon.
  void _scheduleAutoTest() {
    _autoTest?.cancel();
    _probeGeneration++;
    final host = Uri.tryParse(
      _normalizeUrl(_serverUrlController.text.trim()),
    )?.host;
    if (host == null || host.isEmpty) return;
    _autoTest = Timer(const Duration(milliseconds: 800), _testConnection);
  }

  String _normalizeUrl(String url) {
    if (url.isEmpty) return '';
    final scheme = RegExp('^https?://', caseSensitive: false).stringMatch(url);
    url = scheme == null
        ? 'https://$url'
        : url.replaceRange(0, scheme.length, scheme.toLowerCase());
    return url.replaceAll(RegExp(r'/+$'), '');
  }

  Future<void> _submit([SsoProvider? provider]) async {
    // The auth notifier starts loading only after the CA refresh. Reserve
    // the form synchronously so two login methods can't race during it.
    if (_submitting || ref.read(authStateProvider).isLoading) return;
    if (provider == null && !_formKey.currentState!.validate()) return;

    final serverUrl = _normalizeUrl(_serverUrlController.text.trim());
    final appClientId = _appClientIdController.text.trim();
    final token = _tokenController.text.trim();
    final useToken = _useTokenLogin;
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    setState(() => _submitting = true);
    try {
      await UserTrustStore.refresh();
      if (!mounted) return;
      final auth = ref.read(authStateProvider.notifier);
      if (widget.addServer) {
        // Not through [auth]: its logins replace the current session.
        final service = ref.read(authServiceProvider);
        final String? newToken;
        if (provider != null) {
          newToken = await service.requestSsoToken(
            serverUrl,
            provider,
            appClientId: appClientId,
          );
        } else if (useToken) {
          await service.verifyToken(serverUrl, token);
          newToken = token;
        } else {
          newToken = await service.requestToken(serverUrl, username, password);
        }
        // Null: the browser was closed. Unmounted: the user gave up.
        if (newToken == null || !mounted) return;
        await _saveServer(serverUrl, newToken);
      } else if (provider != null) {
        await auth.loginWithSso(serverUrl, provider, appClientId: appClientId);
      } else if (useToken) {
        await auth.loginWithToken(serverUrl, token);
      } else {
        await auth.loginWithCredentials(serverUrl, username, password);
      }
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.loginConnectionError(friendlyApiMessage(e)),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _saveServer(String serverUrl, String token) async {
    final name = _profileNameController.text.trim();
    // Taken now: the user can leave this screen before the server answers.
    final messenger = ScaffoldMessenger.of(context);
    final profiles = ref.read(serverProfilesNotifierProvider.notifier);
    _adding = profiles;
    final error = await profiles.addServer(
          name: name.isEmpty ? Uri.parse(serverUrl).host : name,
          serverUrl: serverUrl,
          token: token,
        );
    _adding = null;
    if (error != null) {
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }
    if (!mounted) return;
    // Not when the switch was cancelled or the user signed out meanwhile.
    if (ref.read(authStateProvider).valueOrNull?.token == token) {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isLoading = _submitting || authState.isLoading;
    final tokens = AppTokens.of(context);
    final connectionReason = _connectionReason;
    final l10n = context.l10n;

    // Loaded before submitting: a server can only be added to a known list.
    if (widget.addServer) ref.watch(serverProfilesNotifierProvider);

    return Scaffold(
      appBar: widget.addServer
          ? AppBar(title: Text(l10n.settingsAddServer))
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 64,
                        color: tokens.accentEmphasis,
                      ),
                      const SizedBox(height: Spacing.lg),
                      Text(
                        'Paperless Go',
                        style: Theme.of(context).textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: Spacing.sm),
                      Text(
                        l10n.loginSubtitle,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: tokens.inkSoft),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: Spacing.xxl),

                      if (widget.addServer) ...[
                        TextFormField(
                          readOnly: _submitting,
                          controller: _profileNameController,
                          decoration: InputDecoration(
                            labelText: l10n.settingsProfileNameLabel,
                            hintText: l10n.settingsProfileNameHint,
                            prefixIcon: const Icon(Icons.label_outline),
                          ),
                        ),
                        const SizedBox(height: Spacing.lg),
                      ],

                      // Server URL
                      TextFormField(
                        readOnly: _submitting,
                        controller: _serverUrlController,
                        decoration: InputDecoration(
                          labelText: l10n.loginServerUrlLabel,
                          hintText: 'https://paperless.example.com',
                          prefixIcon: const Icon(Icons.dns_outlined),
                          suffixIcon: _testing
                              ? const Padding(
                                  padding: EdgeInsets.all(Spacing.md),
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : IconButton(
                                  icon: Icon(
                                    _connectionOk == null
                                        ? Icons.wifi_find
                                        : _connectionOk!
                                        ? Icons.check_circle
                                        : Icons.error,
                                    color: _connectionOk == null
                                        ? null
                                        : _connectionOk!
                                        ? tokens.accentEmphasis
                                        : tokens.stamp,
                                  ),
                                  onPressed: _testConnection,
                                  tooltip: l10n.loginTestConnectionTooltip,
                                ),
                        ),
                        inputFormatters: [_RepeatedSchemeFormatter()],
                        autofillHints: const [AutofillHints.url],
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        validator: (v) {
                          if (v == null ||
                              v.trim().isEmpty ||
                              v.trim() == 'https://') {
                            return l10n.loginServerUrlRequired;
                          }
                          final url = v.trim().toLowerCase();
                          if (!url.startsWith('http://') &&
                              !url.startsWith('https://')) {
                            return l10n.loginServerUrlSchemeRequired;
                          }
                          if (url.startsWith('http://')) {
                            return l10n.loginServerUrlHttpBlocked;
                          }
                          final parsed = Uri.tryParse(v.trim());
                          if (parsed == null || parsed.host.isEmpty) {
                            return l10n.loginServerUrlInvalid;
                          }
                          return null;
                        },
                        onFieldSubmitted: (_) => _testConnection(),
                        onChanged: (_) {
                          _appClientIdController.clear();
                          _scheduleAutoTest();
                          setState(() {
                            // Refresh for HTTP warning, and drop any stale
                            // reason from testing a previously-typed URL.
                            _testing = false;
                            _connectionOk = null;
                            _connectionReason = null;
                            _ssoProviders = const [];
                          });
                        },
                      ),

                      // HTTP warning
                      if (_serverUrlController.text
                          .trim()
                          .toLowerCase()
                          .startsWith('http://'))
                        Padding(
                          padding: const EdgeInsets.only(top: Spacing.sm),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 16,
                                color: tokens.stamp,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  l10n.loginHttpWarning,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: tokens.stamp),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Connection test failure reason
                      if (_connectionOk == false && connectionReason != null)
                        Padding(
                          padding: const EdgeInsets.only(top: Spacing.sm),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 16,
                                color: tokens.stamp,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  connectionReason,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: tokens.stamp),
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: Spacing.lg),

                      // Token/credentials toggle
                      SwitchListTile(
                        title: Text(l10n.loginUseApiToken),
                        value: _useTokenLogin,
                        onChanged: (v) => setState(() => _useTokenLogin = v),
                        contentPadding: EdgeInsets.zero,
                      ),
                      const SizedBox(height: Spacing.sm),

                      if (_useTokenLogin) ...[
                        TextFormField(
                          controller: _tokenController,
                          decoration: InputDecoration(
                            labelText: l10n.loginApiTokenLabel,
                            prefixIcon: const Icon(Icons.key_outlined),
                          ),
                          autocorrect: false,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return l10n.loginApiTokenRequired;
                            }
                            return null;
                          },
                        ),
                      ] else ...[
                        TextFormField(
                          controller: _usernameController,
                          decoration: InputDecoration(
                            labelText: l10n.commonUsername,
                            prefixIcon: const Icon(Icons.person_outlined),
                          ),
                          autofillHints: const [AutofillHints.username],
                          autocorrect: false,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return l10n.loginUsernameRequired;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: Spacing.lg),
                        TextFormField(
                          controller: _passwordController,
                          decoration: InputDecoration(
                            labelText: l10n.commonPassword,
                            prefixIcon: const Icon(Icons.lock_outlined),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              tooltip: _obscurePassword
                                  ? l10n.loginShowPassword
                                  : l10n.loginHidePassword,
                            ),
                          ),
                          autofillHints: const [AutofillHints.password],
                          obscureText: _obscurePassword,
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return l10n.loginPasswordRequired;
                            }
                            return null;
                          },
                        ),
                      ],

                      const SizedBox(height: Spacing.xl),
                      FilledButton(
                        onPressed: isLoading
                            ? null
                            : () {
                                TextInput.finishAutofillContext();
                                _submit();
                              },
                        child: isLoading
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: tokens.onAccent,
                                ),
                              )
                            : Text(
                                widget.addServer
                                    ? l10n.settingsAddServer
                                    : l10n.loginSubmit,
                              ),
                      ),
                      if (_ssoProviders.isNotEmpty) ...[
                        const SizedBox(height: Spacing.lg),
                        for (final provider in _ssoProviders)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Spacing.sm),
                            child: OutlinedButton.icon(
                              onPressed: isLoading
                                  ? null
                                  : () => _submit(provider),
                              icon: const Icon(Icons.open_in_browser),
                              label: Text(l10n.loginWithProvider(provider.name)),
                            ),
                          ),
                        ExpansionTile(
                          title: Text(l10n.loginAdvanced),
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: const EdgeInsets.only(
                            bottom: Spacing.sm,
                          ),
                          children: [
                            TextFormField(
                              controller: _appClientIdController,
                              decoration: InputDecoration(
                                labelText: l10n.loginClientId,
                                helperText: l10n.loginClientIdHint,
                                helperMaxLines: 3,
                              ),
                              autocorrect: false,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The field starts with `https://`, so pasting a full address after it gives
/// `https://https://…`. Keeps only the last scheme, the one the user entered.
class _RepeatedSchemeFormatter extends TextInputFormatter {
  static final _repeated = RegExp(
    r'^\s*(?:https?://\s*)+(?=https?://)',
    caseSensitive: false,
  );

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final extra = _repeated.stringMatch(newValue.text)?.length ?? 0;
    if (extra == 0) return newValue;
    final text = newValue.text.substring(extra);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: (newValue.selection.extentOffset - extra).clamp(0, text.length),
      ),
    );
  }
}
