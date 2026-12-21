import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/features/documents/document_detail_screen.dart';

void main() {
  testWidgets('scrolling past 20 OCR lines reveals the selectable final line', (
    tester,
  ) async {
    final content = List.filled(80, 'OCR line').join('\n');
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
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
