import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/more/presentation/widgets/me_card.dart';
import 'package:flutter_pecha/features/practice/data/models/routine_model.dart';
import 'package:flutter_pecha/features/practice/domain/daily_check_log.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/daily_check_provider.dart';
import 'package:flutter_pecha/features/practice/presentation/screens/daily_check_history_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String _keyOf(RoutineBlock block, RoutineItem item) => dailyCheckKey(
  blockId: block.apiTimeBlockId ?? block.id,
  type: item.type.name,
  itemId: item.id,
);

Set<String> _keysOf(RoutineData routine) => {
  for (final block in routine.blocks)
    for (final item in block.items) _keyOf(block, item),
};

/// How much of today's routine is done; opens the history.
class DailyCheckSummary extends ConsumerWidget {
  const DailyCheckSummary({super.key, required this.routine});

  final RoutineData routine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(dailyCheckProvider).valueOrNull;
    final keys = _keysOf(routine);
    if (log == null || keys.isEmpty) return const SizedBox.shrink();
    final done = log.doneOn(DateTime.now()).intersection(keys).length;

    return InkWell(
      onTap:
          () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: 'daily-check-history'),
              builder: (_) => const DailyCheckHistoryScreen(),
            ),
          ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.daily_check_today(done, keys.length),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  AppAssets.caretRight,
                  size: 18,
                  color: meSecondaryTextColor(context),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: done / keys.length,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [child], a practice of the routine, with a button to tick it off today.
class DailyCheckRow extends ConsumerWidget {
  const DailyCheckRow({
    super.key,
    required this.routine,
    required this.block,
    required this.item,
    required this.child,
  });

  final RoutineData routine;
  final RoutineBlock block;
  final RoutineItem item;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(dailyCheckProvider).valueOrNull;
    if (log == null) return child;
    final l10n = context.l10n;
    final key = _keyOf(block, item);
    final done = log.doneOn(DateTime.now()).contains(key);

    return Row(
      children: [
        Expanded(child: child),
        IconButton(
          tooltip: done ? l10n.daily_check_unmark : l10n.daily_check_mark,
          onPressed: () async {
            HapticFeedback.lightImpact();
            final saved = await ref
                .read(dailyCheckProvider.notifier)
                .toggle(key, routineKeys: _keysOf(routine));
            if (saved || !context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.something_went_wrong)),
            );
          },
          icon: Icon(
            done ? AppAssets.checkCircleFill : AppAssets.checkCircle,
            size: 30,
            color:
                done
                    ? Theme.of(context).colorScheme.primary
                    : meSecondaryTextColor(context),
          ),
        ),
      ],
    );
  }
}
