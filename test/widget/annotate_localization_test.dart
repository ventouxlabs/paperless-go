
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/features/annotate/annotate_screen.dart';

import '../helpers/localized_app.dart';

void main() {
  const channel = MethodChannel('com.ventoux.paperlessgo/pdf_renderer');

  Future<void> openPdf(WidgetTester tester, List<Uint8List> pages) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'renderPages');
      return pages;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      ProviderScope(
        child: localizedApp(
          locale: const Locale('fr'),
          home: const AnnotateScreen(pdfPath: '/unused.pdf', title: 'Facture'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('French annotation toolbar and page controls fit a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final page = img.encodePng(img.Image(width: 4, height: 4));
    await openPdf(tester, [page, page]);

    expect(find.text('Facture'), findsOneWidget);
    expect(find.byTooltip('Annuler'), findsOneWidget);
    expect(find.byTooltip('Rétablir'), findsOneWidget);
    expect(find.text('Page 1 sur 2'), findsOneWidget);
    expect(find.text('Stylo'), findsOneWidget);
    expect(find.text('Masquer'), findsOneWidget);
    expect(find.text('Gomme'), findsOneWidget);
    final canvas = tester.getRect(find.byType(InteractiveViewer));
    await tester.tap(find.text('Surligner'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(InteractiveViewer)), canvas);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Page 2 sur 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a PDF with no pages has a French empty state', (tester) async {
    await openPdf(tester, []);
    expect(find.text('Aucune page trouvée'), findsOneWidget);
  });
}
