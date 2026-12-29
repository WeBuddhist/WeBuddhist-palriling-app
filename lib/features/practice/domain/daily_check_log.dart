import 'dart:convert';

/// The practices ticked off on one day.
class DailyCheckDay {
  const DailyCheckDay({required this.done, required this.planned});

  /// Keys of the practices ticked off ([dailyCheckKey]).
  final Set<String> done;

  /// How many practices the routine had when the day was last changed.
  final int planned;

  bool get isFull => planned > 0 && done.length >= planned;
}

/// One practice's place in the routine: the same practice in the morning and
/// in the evening is ticked off separately.
String dailyCheckKey({
  required String blockId,
  required String type,
  required String itemId,
}) => '$blockId|$type|$itemId';

/// Every day with a tick, by local calendar date.
class DailyCheckLog {
  const DailyCheckLog([this.days = const {}]);

  final Map<DateTime, DailyCheckDay> days;

  static DateTime dateOf(DateTime time) =>
      DateTime(time.year, time.month, time.day);

  Set<String> doneOn(DateTime day) => days[dateOf(day)]?.done ?? const {};

  int get daysPractised => days.length;
  int get fullDays => days.values.where((day) => day.isFull).length;
  int get totalDone =>
      days.values.fold(0, (total, day) => total + day.done.length);

  /// The log with [key] ticked or not on [day], whose routine has
  /// [routineKeys]. Ticks of practices no longer in the routine go, so a day
  /// can't count as full on their strength.
  DailyCheckLog toggled(
    String key, {
    required DateTime day,
    required Set<String> routineKeys,
  }) {
    final date = dateOf(day);
    final done = doneOn(date).intersection(routineKeys);
    final next = done.contains(key) ? ({...done}..remove(key)) : {...done, key};
    final changed = {...days}..remove(date);
    if (next.isNotEmpty) {
      changed[date] = DailyCheckDay(done: next, planned: routineKeys.length);
    }
    return DailyCheckLog(changed);
  }

  String encode() => jsonEncode({
    for (final MapEntry(key: date, value: day) in days.entries)
      date.toIso8601String().substring(0, 10): {
        'done': day.done.toList(),
        'planned': day.planned,
      },
  });

  static DailyCheckLog decode(String? stored) {
    if (stored == null) return const DailyCheckLog();
    final json = jsonDecode(stored) as Map<String, dynamic>;
    return DailyCheckLog({
      for (final MapEntry(:key, :value) in json.entries)
        DateTime.parse(key): DailyCheckDay(
          done: ((value as Map)['done'] as List).cast<String>().toSet(),
          planned: value['planned'] as int,
        ),
    });
  }
}
