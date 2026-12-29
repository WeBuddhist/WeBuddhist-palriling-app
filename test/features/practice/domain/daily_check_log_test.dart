import 'package:flutter_pecha/features/practice/domain/daily_check_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final monday = DateTime(2026, 12, 28, 23, 59);
  final tuesday = DateTime(2026, 12, 29, 0, 1);
  const routine = {'a', 'b'};

  DailyCheckLog toggle(DailyCheckLog log, String key, DateTime day) =>
      log.toggled(key, day: day, routineKeys: routine);

  test('counts days, full days and practices', () {
    var log = toggle(const DailyCheckLog(), 'a', monday);
    log = toggle(log, 'b', monday);
    log = toggle(log, 'a', tuesday);

    expect(log.doneOn(monday), {'a', 'b'});
    expect(log.doneOn(tuesday), {'a'});
    expect(log.daysPractised, 2);
    expect(log.fullDays, 1);
    expect(log.totalDone, 3);
  });

  test('taking the last tick off removes the day', () {
    final log = toggle(toggle(const DailyCheckLog(), 'a', monday), 'a', monday);
    expect(log.daysPractised, 0);
  });

  test('a practice removed from the routine no longer counts today', () {
    var log = toggle(const DailyCheckLog(), 'a', monday);
    log = log.toggled('b', day: monday, routineKeys: {'b', 'c'});

    expect(log.doneOn(monday), {'b'});
    expect(log.fullDays, 0);
  });

  test('reads back what it stored', () {
    final log = toggle(const DailyCheckLog(), 'a', monday);
    final read = DailyCheckLog.decode(log.encode());

    expect(read.doneOn(monday), {'a'});
    expect(read.days.values.single.planned, 2);
    expect(DailyCheckLog.decode(null).days, isEmpty);
  });
}
