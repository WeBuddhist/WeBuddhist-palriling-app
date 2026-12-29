import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/storage/storage_service.dart';
import 'package:flutter_pecha/features/practice/data/models/routine_model.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/daily_check_provider.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/daily_check.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStorage implements StorageService {
  final values = <String, Object?>{};

  @override
  Future<T?> get<T>(String key) async => values[key] as T?;

  @override
  Future<bool> set<T>(String key, T value) async {
    values[key] = value;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const tara = RoutineItem(
    id: 'tara',
    title: 'Tara',
    type: RoutineItemType.recitation,
  );
  final morning = RoutineBlock(
    id: 'morning',
    time: const TimeOfDay(hour: 7, minute: 0),
    items: const [tara],
  );
  final evening = RoutineBlock(
    id: 'evening',
    time: const TimeOfDay(hour: 19, minute: 0),
    items: const [tara],
  );
  final routine = RoutineData(blocks: [morning, evening]);

  testWidgets('ticks one practice, shows the count and the history', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dailyCheckProvider.overrideWith(
            (ref) => DailyCheckNotifier(_MemoryStorage(), userId: 'u1'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                DailyCheckSummary(routine: routine),
                for (final block in routine.blocks)
                  DailyCheckRow(
                    routine: routine,
                    block: block,
                    item: tara,
                    child: Text(block.id),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Today: 0 of 2 done'), findsOneWidget);

    // The same practice in the evening stays open.
    await tester.tap(find.byTooltip('Mark as done').first);
    await tester.pumpAndSettle();
    expect(find.text('Today: 1 of 2 done'), findsOneWidget);
    expect(find.byTooltip('Mark as done'), findsOneWidget);

    await tester.tap(find.text('Today: 1 of 2 done'));
    await tester.pumpAndSettle();
    expect(find.text('Practice history'), findsOneWidget);
    expect(find.text('Days practised'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
  });
}
