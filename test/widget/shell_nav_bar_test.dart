import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/app.dart';
import 'package:paperless_go/core/theme.dart';

import '../helpers/localized_app.dart';
import '../test_utils/golden_surface.dart';
import '../test_utils/load_app_fonts.dart';

void main() {
  setUpAll(loadAppFontsOnce);

  testWidgets('French navigation fits with Chat on a narrow phone', (tester) async {
    setGoldenSurfaceSize(tester, const Size(320, 640));
    await tester.pumpWidget(localizedApp(
      locale: const Locale('fr', 'CA'),
      theme: AppTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(1.25)),
        child: const Scaffold(
          bottomNavigationBar: ShellNavBar(location: '/documents', hasChat: true),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Bibliothèque'), findsOneWidget);
    expect(find.text('Réception'), findsOneWidget);
    expect(find.bySemanticsLabel('Numériser'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shell tabs reserve the system navigation inset exactly once', (
    tester,
  ) async {
    Future<void> checkInset(double bottom, {bool keyboard = false}) async {
      await tester.pumpWidget(
        localizedApp(
          home: MediaQuery(
            data: MediaQueryData(
              padding: EdgeInsets.only(bottom: keyboard ? 0 : bottom),
              viewPadding: EdgeInsets.only(bottom: bottom),
              viewInsets: EdgeInsets.only(bottom: keyboard ? 240 : 0),
            ),
            child: const Scaffold(
              bottomNavigationBar: ShellNavBar(
                location: '/documents',
                hasChat: true,
              ),
            ),
          ),
        ),
      );

      final tab = find.ancestor(
        of: find.text('Library'),
        matching: find.byType(InkWell),
      );
      final screenBottom = tester.getBottomLeft(find.byType(Scaffold)).dy;
      expect(screenBottom - tester.getBottomLeft(tab).dy, bottom);
    }

    await checkInset(48);
    await checkInset(48, keyboard: true);
    await checkInset(16);
    await checkInset(0);
  });

  for (final hasChat in [false, true]) {
    for (final bottom in [48.0, 16.0]) {
      testWidgets(
        'narrow phone with 125% text, chat=$hasChat, bottom inset=$bottom',
        (tester) async {
          const size = Size(320, 640);
          setGoldenSurfaceSize(tester, size);
          final inset = EdgeInsets.only(bottom: bottom);
          await tester.pumpWidget(
            localizedApp(
              theme: AppTheme.light(),
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  padding: inset,
                  viewPadding: inset,
                  textScaler: TextScaler.linear(1.25),
                ),
                child: Scaffold(
                  bottomNavigationBar: ShellNavBar(
                    location: '/documents',
                    hasChat: hasChat,
                  ),
                ),
              ),
            ),
          );

          expect(find.text('Chat'), hasChat ? findsOneWidget : findsNothing);
          final targets = find.descendant(
            of: find.byType(ShellNavBar),
            matching: find.byType(InkWell),
          );
          expect(targets, findsNWidgets(hasChat ? 4 : 3));
          for (final target in targets.evaluate()) {
            final button = find.byWidget(target.widget);
            final rect = tester.getRect(button);
            expect(rect.bottom, lessThanOrEqualTo(size.height - bottom));
            expect(
              rect.shortestSide,
              greaterThanOrEqualTo(kMinInteractiveDimension),
            );
            expect(tester.widget<InkWell>(button).onTap, isNotNull);
            expect(button.hitTestable(), findsOneWidget);
            // Also probe near the system row, including the raised Scan button.
            expect(
              button.hitTestable(at: const Alignment(0, 0.9)),
              findsOneWidget,
            );
          }

          for (final label in ['Library', 'Inbox', if (hasChat) 'Chat']) {
            final text = find.text(label);
            final paragraph = tester.renderObject<RenderParagraph>(text);
            expect(paragraph.didExceedMaxLines, isFalse, reason: label);
            expect(
              paragraph.getMaxIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(paragraph.size.width + 0.01),
              reason: '$label must fit without wrapping or clipping',
            );
            expect(
              tester.getBottomLeft(text).dy,
              lessThan(size.height - bottom),
            );
          }
        },
      );
    }
  }
}
