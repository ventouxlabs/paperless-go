import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/dashboard/dashboard_screen.dart';
import 'package:paperless_go/features/dashboard/dashboard_statistics.dart';
import 'package:paperless_go/l10n/l10n.dart';

class _Statistics extends DashboardStatisticsNotifier {
  @override
  Future<DashboardStatistics> build() async =>
      DashboardStatistics.fromJson({'documents_total': 142});
}

void main() {
  testWidgets('French statistics fit a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardStatisticsNotifierProvider.overrideWith(_Statistics.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const DashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.text('142'), findsOneWidget);
    expect(find.text('Chemins de stockage'), findsOneWidget);
    expect(find.byTooltip('Rechercher'), findsOneWidget);
  });
}
