// Run on an isolated Android emulator with a software keyboard. Repeat after
// changing System navigation from three buttons to gestures (or vice versa).
// flutter test integration_test/navigation_device_test.dart -d <emulator-id>
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:paperless_go/app.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/l10n/l10n.dart';

Future<void> _waitForKeyboard(WidgetTester tester, bool open) async {
  final timer = Stopwatch()..start();
  while ((tester.view.viewInsets.bottom > 0) != open &&
      timer.elapsed < const Duration(seconds: 20)) {
    await tester.pump(const Duration(milliseconds: 150));
  }
  expect(
    tester.view.viewInsets.bottom > 0,
    open,
    reason: 'Enable the on-screen keyboard on this Android test device.',
  );
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (final hasChat in [false, true]) {
    testWidgets('Android shell reserves real navigation inset, chat=$hasChat', (
      tester,
    ) async {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      final destinations = {
        '/documents': find.text('Library'),
        '/inbox': find.text('Inbox'),
        '/scan': find.byIcon(Icons.document_scanner_outlined),
        if (hasChat) '/chat': find.text('Chat'),
      };
      final router = GoRouter(
        initialLocation: '/documents',
        routes: [
          for (final path in destinations.keys)
            GoRoute(
              path: path,
              builder: (context, state) => Scaffold(
                body: const SafeArea(child: TextField()),
                bottomNavigationBar: ShellNavBar(
                  location: state.matchedLocation,
                  hasChat: hasChat,
                ),
              ),
            ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
        ),
      );
      await tester.pumpAndSettle();

      final view = tester.view;
      final ratio = view.devicePixelRatio;
      final bottom = view.viewPadding.bottom / ratio;
      expect(
        bottom,
        greaterThan(0),
        reason: 'A visible system bar is required',
      );
      debugPrint('chat=$hasChat, navigationInset=$bottom dp, ratio=$ratio');
      expect(find.text('Chat'), hasChat ? findsOneWidget : findsNothing);

      Future<void> checkTargets() async {
        final systemTop = view.physicalSize.height / ratio - bottom;
        for (final entry in destinations.entries) {
          final button = find.ancestor(
            of: entry.value,
            matching: find.byType(InkWell),
          );
          final bounds = tester.getRect(button);
          expect(bounds.bottom, lessThanOrEqualTo(systemTop + 0.01));
          if (entry.key != '/scan') {
            expect(bounds.bottom, closeTo(systemTop, 0.01));
          }
          expect(button.hitTestable(), findsOneWidget);
          final nearBottom = bounds.bottomCenter - const Offset(0, 3);
          await tester.tapAt(nearBottom);
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, entry.key);
        }
      }

      await checkTargets();
      await tester.tap(find.byType(TextField));
      await _waitForKeyboard(tester, true);
      debugPrint('keyboardInset=${view.viewInsets.bottom / ratio} dp');
      FocusManager.instance.primaryFocus?.unfocus();
      await _waitForKeyboard(tester, false);
      expect(view.viewPadding.bottom / ratio, closeTo(bottom, 0.01));
      await checkTargets();
    });
  }
}
