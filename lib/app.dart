import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'core/auth/auth_provider.dart';
import 'core/auth/start_lock.dart';
import 'core/settings/biometric_grace.dart';
import 'core/settings/start_screen.dart';
import 'core/router/scan_route_args.dart';
import 'core/services/connectivity_service.dart';
import 'core/services/edit_queue_processor.dart';
import 'core/services/upload_queue_service.dart';
import 'core/design_tokens.dart';
import 'core/theme.dart';
import 'features/login/lock_screen.dart';
import 'features/upload/share_intent_handler.dart';
import 'features/ai_chat/chat_screen.dart';
import 'features/ai_chat/native_chat_providers.dart';
import 'features/labels/labels_screen.dart';
import 'features/search/search_screen.dart';
import 'features/custom_fields/custom_fields_screen.dart';
import 'features/templates/templates_screen.dart';
import 'features/workflows/workflow_detail_screen.dart';
import 'features/workflows/workflows_screen.dart';
import 'features/documents/document_detail_screen.dart';
import 'features/documents/document_preview_screen.dart';
import 'features/documents/documents_screen.dart';
import 'features/inbox/inbox_screen.dart';
import 'features/login/login_screen.dart';
import 'features/scanner/enhance_screen.dart';
import 'features/scanner/pdf_preview_screen.dart';
import 'features/scanner/scan_review_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/scanner/scanner_screen.dart';
import 'features/scanner/upload_screen.dart';
import 'features/annotate/annotate_screen.dart';
import 'features/search/similar_screen.dart';
import 'features/trash/trash_screen.dart';
import 'features/upload_queue/upload_queue_screen.dart';
import 'l10n/l10n.dart';

part 'app.g.dart';

/// A ChangeNotifier that triggers GoRouter refreshes when auth state changes.
class _AuthChangeNotifier extends ChangeNotifier {
  _AuthChangeNotifier(Ref ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
  }
}

@Riverpod(keepAlive: true)
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final refreshNotifier = _AuthChangeNotifier(ref);
  ref.onDispose(() => refreshNotifier.dispose());

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    // '/' is not a screen; the redirect resolves it to the start screen
    // the user chose (Library by default) once that setting has loaded.
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: Text(context.l10n.navNotFound)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: Spacing.lg),
            Text(
              context.l10n.navNotFound,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: Spacing.sm),
            Text(
              state.uri.toString(),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: Spacing.xl),
            FilledButton.tonal(
              onPressed: () => GoRouter.of(context).go('/'),
              child: Text(context.l10n.navHome),
            ),
          ],
        ),
      ),
    ),
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final scheme = state.uri.scheme;
      final isPlatformUri =
          scheme == 'content' || scheme == 'file' || scheme == 'paperlessgo';
      final isRoot = state.uri.path == '/';

      // Only the landings below need the start-screen setting. main() reads
      // it before the first frame, so this is synchronous in practice and
      // frame one has a Navigator for a cold-start share to push onto. The
      // async fallback exists for tests and for the (unexpected) case where
      // the value is not loaded yet; it is never used for a plain
      // navigation, which must stay synchronous.
      FutureOr<String> home() {
        final loaded = ref.read(startScreenProvider).valueOrNull;
        if (loaded != null) return loaded.route;
        return ref.read(startScreenProvider.future).then((s) => s.route);
      }

      // Don't redirect while auth state is still loading from storage.
      //
      // A platform-pushed URI is the exception: it is never a real route, so
      // returning null here let it fall through to errorBuilder and flash
      // "Page not found" for the frames between the share arriving and the
      // keystore read completing. Park it on a real screen instead — once auth
      // resolves, refreshListenable re-runs this and sends it where it belongs.
      // '/' gets the same treatment for the same reason: it has no page.
      if (authState.isLoading && !authState.hasError) {
        return isPlatformUri || isRoot ? home() : null;
      }
      final isAuthenticated = authState.valueOrNull?.isAuthenticated ?? false;
      final isLoginRoute = state.matchedLocation == '/login';

      // Intercept Android VIEW/SEND intent URIs (content://, file://) and the
      // paperlessgo:// widget scheme before GoRouter tries to treat them as
      // deep-link paths. Resolved directly to a real registered route in one
      // hop rather than via an intermediate '/' — platform-pushed routes
      // (e.g. onNewIntent on a reused singleTask Activity when a sharing
      // app also sets Intent.data) aren't guaranteed a second redirect pass,
      // and '/' has no route of its own since Dashboard was retired, so a
      // one-hop '/' would show "Page not found" instead of resolving further.
      // A shared file is parked on the start screen; ShareIntentHandler then
      // pushes the upload/scan screen on top of it.
      if (isPlatformUri) {
        if (!isAuthenticated) return '/login';
        if (scheme == 'paperlessgo') {
          final path = state.uri.host;
          if (path == 'scan' || path == 'upload') return '/scan';
        }
        return home();
      }

      // Dashboard was retired in the redesign; '/' resolves to the chosen
      // start screen. Keeping the redirect (rather than deleting the path)
      // preserves old deep links and widget intents.
      if (isRoot) {
        return isAuthenticated ? home() : '/login';
      }

      if (!isAuthenticated && !isLoginRoute) return '/login';
      if (isAuthenticated && isLoginRoute) return home();
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      // Signed in only: the redirect sends everyone else to /login.
      GoRoute(
        path: '/add-server',
        builder: (_, __) => const LoginScreen(addServer: true),
      ),
      GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
      GoRoute(path: '/labels', builder: (_, __) => const LabelsScreen()),
      GoRoute(path: '/workflows', builder: (_, __) => const WorkflowsScreen()),
      GoRoute(
        path: '/custom-fields',
        builder: (_, __) => const CustomFieldsScreen(),
      ),
      GoRoute(path: '/templates', builder: (_, __) => const TemplatesScreen()),
      GoRoute(
        path: '/workflows/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return Scaffold(
              body: Center(child: Text(context.l10n.navWorkflowId)),
            );
          }
          return WorkflowDetailScreen(workflowId: id);
        },
      ),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/trash', builder: (_, __) => const TrashScreen()),
      GoRoute(
        path: '/upload-queue',
        builder: (_, __) => const UploadQueueScreen(),
      ),
      GoRoute(
        path: '/annotate',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          if (extra == null) {
            return Scaffold(body: Center(child: Text(context.l10n.navNoData)));
          }
          return AnnotateScreen(
            pdfPath: extra['pdfPath'] as String,
            title: extra['title'] as String,
          );
        },
      ),
      GoRoute(
        path: '/search/similar/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return Scaffold(body: Center(child: Text(context.l10n.navInvalidId)));
          }
          return SimilarScreen(documentId: id);
        },
      ),
      GoRoute(
        path: '/scan/review',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is! List) {
            return Scaffold(
              body: Center(child: Text(context.l10n.navNoImages)),
            );
          }
          return ScanReviewScreen(imagePaths: extra.cast<String>());
        },
      ),
      GoRoute(
        path: '/scan/enhance',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is! List) {
            return Scaffold(
              body: Center(child: Text(context.l10n.navNoImages)),
            );
          }
          return EnhanceScreen(imagePaths: extra.cast<String>());
        },
      ),
      GoRoute(
        path: '/scan/pdf-preview',
        builder: (context, state) {
          final args = parsePdfPreviewArgs(state.extra);
          if (args == null) {
            return Scaffold(
              body: Center(child: Text(context.l10n.navNoImages)),
            );
          }
          return PdfPreviewScreen(
            imagePaths: args.imagePaths,
            preProcessed: args.preProcessed,
            ocrImagePath: args.ocrImagePath,
          );
        },
      ),
      GoRoute(
        path: '/scan/upload',
        builder: (context, state) {
          final params = parseUploadArgs(state.extra);
          if (params == null) {
            return Scaffold(
              body: Center(child: Text(context.l10n.navNoUpload)),
            );
          }
          return UploadScreen(params: params);
        },
      ),
      GoRoute(
        path: '/documents/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return Scaffold(
              body: Center(child: Text(context.l10n.navDocumentId)),
            );
          }
          return DocumentDetailScreen(
            documentId: id,
            searchQuery: state.uri.queryParameters['query'],
          );
        },
        routes: [
          GoRoute(
            path: 'preview',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              if (id == null) {
                return Scaffold(
                  body: Center(child: Text(context.l10n.navDocumentId)),
                );
              }
              return DocumentPreviewScreen(
                documentId: id,
                initialQuery: state.uri.queryParameters['query'],
              );
            },
          ),
          GoRoute(
            path: 'chat',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              if (id == null) {
                return Scaffold(
                  body: Center(child: Text(context.l10n.navDocumentId)),
                );
              }
              final title =
                  state.uri.queryParameters['title'] ?? context.l10n.navDocument(id);
              return ChatScreen(documentId: id, documentTitle: title);
            },
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => _AppShell(child: child),
        routes: [
          GoRoute(path: '/inbox', builder: (_, __) => const InboxScreen()),
          GoRoute(
            path: '/documents',
            builder: (_, __) => const DocumentsScreen(),
          ),
          GoRoute(path: '/scan', builder: (_, __) => const ScannerScreen()),
          GoRoute(path: '/chat', builder: (_, __) => const ChatScreen()),
        ],
      ),
    ],
  );
}

class PaperlessGoApp extends ConsumerStatefulWidget {
  /// Whether the biometric lock applies at process start. Anything but
  /// [StartLock.unlocked] begins locked, so no document data renders before
  /// the first unlock.
  final StartLock startLock;

  const PaperlessGoApp({super.key, this.startLock = StartLock.unlocked});

  @override
  ConsumerState<PaperlessGoApp> createState() => _PaperlessGoAppState();
}

class _PaperlessGoAppState extends ConsumerState<PaperlessGoApp>
    with WidgetsBindingObserver {
  DateTime? _pausedAt;
  late bool _isLocked = widget.startLock.startsLocked;
  late final _shareIntentHandler = ShareIntentHandler(
    rootNavigatorKey,
    () => ref.read(authStateProvider).valueOrNull?.isAuthenticated ?? false,
  );
  bool _shareIntentInitialized = false;
  bool _wasAuthenticated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Start loading before the first background transition.
    ref.read(biometricLockProvider);
    ref.read(biometricGraceProvider);
    if (widget.startLock == StartLock.unknown) _resolveUnknownLock();
  }

  /// The setting was unreadable at startup, so we began locked. Re-read it
  /// and release the lock only on a definite "off"; a failing read stays
  /// locked (the lock screen offers Sign out if the device cannot
  /// authenticate).
  Future<void> _resolveUnknownLock() async {
    try {
      final enabled = await ref.read(secureStorageProvider).getBiometricLock();
      if (mounted && !enabled) setState(() => _isLocked = false);
    } catch (_) {
      // Stay locked.
    }
  }

  Future<void> _signOutFromLock() async {
    // Clear the session first; the lock only lifts once nothing is left to
    // protect. Turn the lock off too so the next login is not gated by an
    // authenticator this device cannot provide.
    try {
      await ref.read(authStateProvider.notifier).logout();
    } catch (e) {
      // The session is still there: stay locked rather than expose it.
      debugPrint('Sign out from the lock screen failed: $e');
      return;
    }
    await ref.read(biometricLockProvider.notifier).setEnabled(false);
    if (mounted) setState(() => _isLocked = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shareIntentHandler.dispose();
    super.dispose();
  }

  bool get _lockEnabled => ref
      .read(biometricLockProvider.notifier)
      .enabledForPause(startsLocked: widget.startLock.startsLocked);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused &&
        !_isLocked &&
        _pausedAt == null &&
        _lockEnabled) {
      // Only an unlocked session can enter grace. Never persist this time.
      setState(() => _pausedAt = DateTime.now());
    }
    // A share/open-with that arrived via onNewIntent before the app was
    // fully resumed gets queued by ShareIntentHandler._pushRoute rather than
    // pushed immediately (see its doc comment) — flush it now that we are.
    if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      if (pausedAt != null) {
        final grace = ref.read(biometricGraceProvider).valueOrNull ??
            BiometricGrace.immediately;
        setState(() {
          _pausedAt = null;
          if (_lockEnabled &&
              grace.requiresUnlock(DateTime.now().difference(pausedAt))) {
            _isLocked = true;
          }
        });
      }
      _shareIntentHandler.flushPendingShare();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeNotifierProvider);

    // Flush any share/open-with that arrived while logged out (#24) once
    // login succeeds. Keyed on the unauthenticated->authenticated edge, not
    // just "is authenticated now", so this doesn't refire on every rebuild.
    ref.listen(authStateProvider, (previous, next) {
      final isAuthenticated = next.valueOrNull?.isAuthenticated ?? false;
      if (!_wasAuthenticated && isAuthenticated) {
        _shareIntentHandler.flushPendingShare();
      }
      _wasAuthenticated = isAuthenticated;
    });

    return MaterialApp.router(
      title: 'Paperless Go',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        // Initialize share intent handler once
        if (!_shareIntentInitialized) {
          _shareIntentInitialized = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _shareIntentHandler.initialize();
          });
        }
        final content = child ?? const SizedBox.shrink();
        // Always wrap in Stack to avoid widget tree restructuring
        // that causes '_dependents.isEmpty' assertion failures when
        // the biometric lock state changes asynchronously.
        return Stack(
          children: [
            content,
            // Cover inactive frames until the resume check has completed.
            if (_pausedAt != null)
              const Positioned.fill(
                child: BlockSemantics(child: ColoredBox(color: Colors.black)),
              ),
            if (_isLocked)
              Positioned.fill(
                child: BlockSemantics(
                  child: LockScreen(
                    onUnlocked: () => setState(() => _isLocked = false),
                    onSignOut: _signOutFromLock,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AppShell extends ConsumerWidget {
  final Widget child;
  const _AppShell({required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final isOnline = ref.watch(connectivityNotifierProvider);
    final hasChat = ref.watch(chatAvailableProvider);

    // Keep upload queue service alive
    ref.watch(uploadQueueServiceProvider);
    // Keep edit queue processor alive; re-runs when connectivity changes
    ref.watch(editQueueProcessorProvider);

    return Scaffold(
      body: Column(
        children: [
          if (!isOnline)
            MaterialBanner(
              content: Text(context.l10n.navOffline),
              leading: const Icon(Icons.cloud_off),
              backgroundColor: Theme.of(context).colorScheme.errorContainer,
              actions: const [SizedBox.shrink()],
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.lg,
                vertical: Spacing.sm,
              ),
            ),
          Expanded(child: child),
        ],
      ),
      bottomNavigationBar: ShellNavBar(location: location, hasChat: hasChat),
    );
  }
}

/// Redesigned bottom nav: 3 destinations (Library, Inbox, Chat) plus a
/// raised circular accent-filled Scan button in the center — the single
/// visually-elevated primary action of the shell.
class ShellNavBar extends StatelessWidget {
  const ShellNavBar({super.key, required this.location, required this.hasChat});

  final String location;
  final bool hasChat;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final onScan = location.startsWith('/scan');

    return Container(
      decoration: BoxDecoration(
        color: tokens.card,
        border: Border(top: BorderSide(color: tokens.line)),
      ),
      child: SafeArea(
        top: false,
        // Keep the system inset when the keyboard consumes padding.
        maintainBottomViewPadding: true,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.folder_outlined,
                selectedIcon: Icons.folder,
                label: context.l10n.navLibrary,
                selected: location.startsWith('/documents'),
                onTap: () => context.go('/documents'),
              ),
              _NavItem(
                icon: Icons.inbox_outlined,
                selectedIcon: Icons.inbox,
                label: context.l10n.navInbox,
                selected: location.startsWith('/inbox'),
                onTap: () => context.go('/inbox'),
              ),
              Expanded(
                child: Center(
                  child: Transform.translate(
                    offset: const Offset(0, -12),
                    child: Material(
                      color: tokens.accentFill,
                      shape: CircleBorder(
                        side: onScan
                            ? BorderSide(color: tokens.accentEmphasis, width: 2)
                            : BorderSide.none,
                      ),
                      child: InkWell(
                        onTap: () => context.go('/scan'),
                        customBorder: const CircleBorder(),
                        child: Semantics(
                          button: true,
                          selected: onScan,
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: Icon(
                              Icons.document_scanner_outlined,
                              color: Colors.white,
                              semanticLabel: context.l10n.navScan,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (hasChat)
                _NavItem(
                  icon: Icons.chat_bubble_outline,
                  selectedIcon: Icons.chat_bubble,
                  label: context.l10n.navChat,
                  selected: location.startsWith('/chat'),
                  onTap: () => context.go('/chat'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final color = selected ? tokens.accentEmphasis : tokens.inkSoft;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Semantics(
          selected: selected,
          button: true,
          // The visible text is the label: a second one here is read twice.
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? selectedIcon : icon, color: color),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
