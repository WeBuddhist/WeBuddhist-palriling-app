import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_events_page.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/home/presentation/screens/community_events_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' show Either, Left, Right;

GroupEvent _event(String title, {int? days, bool isRecurring = false}) {
  final date =
      days == null ? null : DateTime.now().toUtc().add(Duration(days: days));
  return GroupEvent(
    id: title,
    groupId: 'space',
    title: title,
    startDate: date,
    endDate: date?.add(const Duration(hours: 2)),
    isRecurring: isRecurring,
  );
}

Future<void> _pump(
  WidgetTester tester,
  Either<Failure, GroupEventsPage> result,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        groupEventsProvider.overrideWith(
          () => GroupEventsNotifier((ref, id, bind) => result),
        ),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CommunityEventsScreen(spaceId: 'space'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('soonest upcoming first, latest past first, undated last', () {
    final (:upcoming, :past) = splitEvents([
      _event('undated'),
      _event('next week', days: 7),
      _event('last month', days: -30),
      _event('tomorrow', days: 1),
      _event('two days ago', days: -2),
      _event('every week', days: -60, isRecurring: true),
    ], DateTime.now());

    expect(upcoming.map((e) => e.title), [
      'every week',
      'tomorrow',
      'next week',
      'undated',
    ]);
    expect(past.map((e) => e.title), ['two days ago', 'last month']);
  });

  testWidgets('past events sit on their own tab', (tester) async {
    await _pump(
      tester,
      Right(
        GroupEventsPage(
          events: [_event('Puja', days: 3), _event('Teaching', days: -3)],
        ),
      ),
    );
    expect(find.text('Puja'), findsOneWidget);
    expect(find.text('Teaching'), findsNothing);

    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();
    expect(find.text('Teaching'), findsOneWidget);
  });

  testWidgets('says when there are none', (tester) async {
    await _pump(tester, const Right(GroupEventsPage(events: [])));
    expect(find.text('No upcoming events'), findsOneWidget);
  });

  testWidgets('offers a retry when loading failed', (tester) async {
    await _pump(tester, const Left(ServerFailure('500')));
    expect(
      find.text('Unable to load events. Please try again.'),
      findsOneWidget,
    );
  });
}
