import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/storage/storage_keys.dart';
import 'package:flutter_pecha/core/storage/storage_service.dart';
import 'package:flutter_pecha/features/aspirations/domain/aspiration.dart';
import 'package:flutter_pecha/features/aspirations/presentation/aspirations_provider.dart';
import 'package:flutter_pecha/features/aspirations/presentation/aspirations_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStorage implements StorageService {
  final values = <String, Object?>{};
  bool failWrites = false;

  @override
  Future<T?> get<T>(String key) async => values[key] as T?;

  @override
  Future<bool> set<T>(String key, T value) async {
    if (failWrites) return false;
    values[key] = value;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<AspirationsNotifier> _open(_MemoryStorage storage, String? user) async {
  final notifier = AspirationsNotifier(storage, userId: user);
  await notifier.load();
  return notifier;
}

void main() {
  group('AspirationsNotifier', () {
    test('keeps what was written, newest first, after a restart', () async {
      final storage = _MemoryStorage();
      final first = await _open(storage, 'u1');
      await first.add(' May all beings be happy ');
      await first.add('Finish the retreat');
      final id = first.state.requireValue.last.id;
      await first.setFulfilled(id, true);

      final items = (await _open(storage, 'u1')).state.requireValue;
      expect(items.map((item) => item.text), [
        'Finish the retreat',
        'May all beings be happy',
      ]);
      expect(items.map((item) => item.isFulfilled), [false, true]);
    });

    test('one account never sees another\'s', () async {
      final storage = _MemoryStorage();
      await (await _open(storage, 'u1')).add('Private');

      expect((await _open(storage, 'u2')).state.requireValue, isEmpty);
      expect((await _open(storage, null)).state.requireValue, isEmpty);
    });

    test('a write that fails leaves the list as it was', () async {
      final storage = _MemoryStorage();
      final notifier = await _open(storage, 'u1');
      await notifier.add('Kept');
      storage.failWrites = true;

      expect(await notifier.add('Lost'), isFalse);
      expect(notifier.state.requireValue.single.text, 'Kept');
    });

    test('a list that cannot be read is not written over', () async {
      final storage = _MemoryStorage();
      final key = StorageKeys.aspirationsFor('u1');
      storage.values[key] = 'broken';
      final notifier = await _open(storage, 'u1');

      expect(notifier.state.hasError, isTrue);
      expect(await notifier.add('New'), isFalse);
      expect(storage.values[key], 'broken');
    });
  });

  testWidgets('write, fulfil and delete an aspiration', (tester) async {
    final storage = _MemoryStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aspirationsProvider.overrideWith(
            (ref) => AspirationsNotifier(storage, userId: 'u1'),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AspirationsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No aspirations yet'), findsOneWidget);

    await tester.tap(find.text('New aspiration'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Practise every day');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Practise every day'), findsOneWidget);

    await tester.tap(find.byTooltip('Mark as fulfilled'));
    await tester.pumpAndSettle();
    expect(find.text('Fulfilled'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.adaptive.more));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No aspirations yet'), findsOneWidget);
    expect(
      Aspiration.decodeList(
        storage.values[StorageKeys.aspirationsFor('u1')] as String?,
      ),
      isEmpty,
    );
  });
}
