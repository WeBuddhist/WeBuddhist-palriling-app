// Each brand shows the ways in to the features it has on, and only those.
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/brand/brand.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/home_shortcuts_row.dart';
import 'package:flutter_pecha/features/more/presentation/widgets/me_links_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  ProviderScope(
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  ),
);

Matcher _shownWhen(bool on) => on ? findsOneWidget : findsNothing;

void main() {
  testWidgets('Home shortcuts', (tester) async {
    await _pump(tester, const HomeShortcutsRow());

    expect(find.text('Mala'), _shownWhen(Brand.featureMala));
    expect(find.text('Timer'), _shownWhen(Brand.featureTimer));
    expect(find.text('Events'), _shownWhen(Brand.featureEvents));
  });

  testWidgets('Me rows', (tester) async {
    await _pump(tester, const MeLinksCard(stats: null));

    expect(find.text('Aspirations'), _shownWhen(Brand.featureAspirations));
    expect(
      find.text('About ${Brand.appName}'),
      _shownWhen(Brand.featureSpaces && Brand.spaceId.isNotEmpty),
    );
  });

  test('WeBuddhist has none of the community features', () {
    if (Brand.id != 'webuddhist') return;
    expect(Brand.featureEvents, isFalse);
    expect(Brand.featureDailyCheck, isFalse);
    expect(Brand.featureAspirations, isFalse);
    expect(Brand.spaceId, isEmpty);
  });
}
