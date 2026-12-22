import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/features/documents/document_content_section.dart';

import '../../helpers/localized_app.dart';

void main() {
  testWidgets('French heading preserves the original OCR text', (tester) async {
    const content = 'Invoice 401 — réception';
    await tester.pumpWidget(
      localizedApp(
        locale: const Locale('fr'),
        home: const Scaffold(body: DocumentContentSection(content: content)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Contenu'), findsOneWidget);
    expect(find.text(content, findRichText: true), findsOneWidget);
  });

  testWidgets('scrolling past 20 OCR lines reveals the selectable final line', (
    tester,
  ) async {
    final content = List.filled(80, 'OCR line').join('\n');
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      localizedApp(
        home: Scaffold(
          body: ListView(
            controller: controller,
            children: [DocumentContentSection(content: content)],
          ),
        ),
      ),
    );

    final text = find.descendant(
      of: find.byType(SelectionArea),
      matching: find.byType(RichText),
    );
    final paragraph = tester.renderObject<RenderParagraph>(text);
    final lastCharacter = paragraph.getBoxesForSelection(
      TextSelection(
        baseOffset: content.length - 1,
        extentOffset: content.length,
      ),
    );
    expect(lastCharacter, isNotEmpty);
    final point = lastCharacter.last.toRect().center;
    final viewport = tester.getRect(find.byType(ListView));
    expect(paragraph.localToGlobal(point).dy, greaterThan(viewport.bottom));

    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    expect(viewport.contains(paragraph.localToGlobal(point)), isTrue);
  });
}
