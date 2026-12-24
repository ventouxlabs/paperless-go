import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/shared/widgets/stamp_chip.dart';

import '../../helpers/localized_app.dart';

void main() {
  for (final (name, onTap, onDeleted) in [
    ('plain', null, null),
    ('tappable', () {}, null),
    ('removable', null, () {}),
  ]) {
    testWidgets('$name chips share a row when there is room', (tester) async {
      await tester.pumpWidget(
        localizedApp(
          home: Scaffold(
            body: Wrap(
              children: [
                for (final label in ['One', 'Two', 'Three'])
                  StampChip(label: label, onTap: onTap, onDeleted: onDeleted),
              ],
            ),
          ),
        ),
      );
      final rows = {
        for (final label in ['One', 'Two', 'Three'])
          tester.getCenter(find.text(label)).dy.round(),
      };
      expect(rows, hasLength(1));
    });
  }
}
