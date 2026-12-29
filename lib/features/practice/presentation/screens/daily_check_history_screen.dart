import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/intl_format_locale.dart';
import 'package:flutter_pecha/core/widgets/error_state_widget.dart';
import 'package:flutter_pecha/features/more/presentation/widgets/me_card.dart';
import 'package:flutter_pecha/features/more/presentation/widgets/practice_month_grid.dart';
import 'package:flutter_pecha/features/practice/domain/daily_check_log.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/daily_check_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// The days practices were ticked off, month by month, with the totals.
class DailyCheckHistoryScreen extends ConsumerStatefulWidget {
  const DailyCheckHistoryScreen({super.key});

  @override
  ConsumerState<DailyCheckHistoryScreen> createState() =>
      _DailyCheckHistoryScreenState();
}

class _DailyCheckHistoryScreenState
    extends ConsumerState<DailyCheckHistoryScreen> {
  final _today = DailyCheckLog.dateOf(DateTime.now());
  late var _month = DateTime(_today.year, _today.month);

  void _move(int months) => setState(
    () => _month = DateTime(_month.year, _month.month + months),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final material = MaterialLocalizations.of(context);
    final isCurrentMonth =
        _month.year == _today.year && _month.month == _today.month;

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: Text(l10n.daily_check_history),
      ),
      body: SafeArea(
        child: ref
            .watch(dailyCheckProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error:
                  (error, _) => Center(
                    child: ErrorStateWidget(
                      error: error,
                      customMessage: l10n.something_went_wrong,
                      onRetry: ref.read(dailyCheckProvider.notifier).load,
                    ),
                  ),
              data:
                  (log) => ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      MeCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  tooltip: material.previousMonthTooltip,
                                  onPressed: () => _move(-1),
                                  icon: const Icon(AppAssets.caretLeft),
                                ),
                                Expanded(
                                  child: Text(
                                    DateFormat.yMMMM(
                                      intlFormatLocaleOf(context),
                                    ).format(_month),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: material.nextMonthTooltip,
                                  onPressed:
                                      isCurrentMonth ? null : () => _move(1),
                                  icon: const Icon(AppAssets.caretRight),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            PracticeMonthGrid(
                              month: _month,
                              practiced: log.days.keys.toSet(),
                              today: _today,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      MeRowsCard(
                        rows: [
                          for (final (label, count) in [
                            (l10n.daily_check_days, log.daysPractised),
                            (l10n.daily_check_full_days, log.fullDays),
                            (l10n.daily_check_total, log.totalDone),
                          ])
                            MeRow(
                              label: label,
                              value: '$count',
                              boldValue: true,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.daily_check_note,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: meSecondaryTextColor(context),
                        ),
                      ),
                    ],
                  ),
            ),
      ),
    );
  }
}
