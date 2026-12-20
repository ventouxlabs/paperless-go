import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/app.dart';

void main() {
  testWidgets('shell tabs reserve the system navigation inset exactly once', (
    tester,
  ) async {
    Future<void> checkInset(double bottom, {bool keyboard = false}) async {
      await tester.pumpWidget(
        MaterialApp(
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
}
