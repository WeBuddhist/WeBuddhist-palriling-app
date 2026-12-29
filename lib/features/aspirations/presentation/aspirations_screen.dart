import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/intl_format_locale.dart';
import 'package:flutter_pecha/core/widgets/error_state_widget.dart';
import 'package:flutter_pecha/features/aspirations/domain/aspiration.dart';
import 'package:flutter_pecha/features/aspirations/presentation/aspirations_provider.dart';
import 'package:flutter_pecha/features/more/presentation/widgets/me_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// The user's private aspirations: write, change, mark as fulfilled, delete.
class AspirationsScreen extends ConsumerWidget {
  const AspirationsScreen({super.key});

  Future<void> _write(
    BuildContext context,
    WidgetRef ref, [
    Aspiration? current,
  ]) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _AspirationDialog(current: current),
    );
    if (text == null || !context.mounted) return;
    final notifier = ref.read(aspirationsProvider.notifier);
    await _report(
      context,
      current == null ? notifier.add(text) : notifier.edit(current.id, text),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Aspiration item,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text(l10n.aspirations_delete_confirm),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.delete),
              ),
            ],
          ),
    );
    if (confirmed != true || !context.mounted) return;
    await _report(
      context,
      ref.read(aspirationsProvider.notifier).remove(item.id),
    );
  }

  Future<void> _report(BuildContext context, Future<bool> change) async {
    final saved = await change;
    if (saved || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.something_went_wrong)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final aspirations = ref.watch(aspirationsProvider);

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: Text(l10n.aspirations_title),
      ),
      floatingActionButton:
          aspirations.hasValue && !aspirations.hasError
              ? FloatingActionButton.extended(
                onPressed: () => _write(context, ref),
                icon: const Icon(AppAssets.plus),
                label: Text(l10n.aspirations_new),
              )
              : null,
      body: SafeArea(
        child: aspirations.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (error, _) => Center(
                child: ErrorStateWidget(
                  error: error,
                  customMessage: l10n.something_went_wrong,
                  onRetry: ref.read(aspirationsProvider.notifier).load,
                ),
              ),
          data: (items) {
            final open = items.where((item) => !item.isFulfilled);
            final fulfilled = items.where((item) => item.isFulfilled);
            Widget card(Aspiration item) => _AspirationCard(
              item: item,
              onEdit: () => _write(context, ref, item),
              onDelete: () => _delete(context, ref, item),
              onFulfilledChanged:
                  (value) => _report(
                    context,
                    ref
                        .read(aspirationsProvider.notifier)
                        .setFulfilled(item.id, value),
                  ),
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
              children: [
                Text(
                  l10n.aspirations_note,
                  style: TextStyle(
                    fontSize: 15,
                    color: meSecondaryTextColor(context),
                  ),
                ),
                const SizedBox(height: 16),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 64),
                    child: Text(
                      l10n.aspirations_empty,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ...open.map(card),
                if (fulfilled.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    l10n.aspirations_fulfilled,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...fulfilled.map(card),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

enum _CardAction { edit, delete }

class _AspirationCard extends StatelessWidget {
  const _AspirationCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
    required this.onFulfilledChanged,
  });

  final Aspiration item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onFulfilledChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MeCard(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              tooltip:
                  item.isFulfilled
                      ? l10n.aspirations_unmark
                      : l10n.aspirations_mark,
              onPressed: () => onFulfilledChanged(!item.isFulfilled),
              icon: Icon(
                item.isFulfilled
                    ? AppAssets.checkCircleFill
                    : AppAssets.checkCircle,
                size: 28,
                color:
                    item.isFulfilled
                        ? Theme.of(context).colorScheme.primary
                        : meSecondaryTextColor(context),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.text,
                      style: const TextStyle(fontSize: 18, height: 1.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat.yMMMd(
                        intlFormatLocaleOf(context),
                      ).format(item.createdAt),
                      style: TextStyle(
                        fontSize: 14,
                        color: meSecondaryTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            PopupMenuButton<_CardAction>(
              onSelected:
                  (action) => switch (action) {
                    _CardAction.edit => onEdit(),
                    _CardAction.delete => onDelete(),
                  },
              itemBuilder:
                  (_) => [
                    PopupMenuItem(
                      value: _CardAction.edit,
                      child: Text(l10n.edit),
                    ),
                    PopupMenuItem(
                      value: _CardAction.delete,
                      child: Text(l10n.delete),
                    ),
                  ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pops the text to save, or null when cancelled.
class _AspirationDialog extends StatefulWidget {
  const _AspirationDialog({this.current});

  final Aspiration? current;

  @override
  State<_AspirationDialog> createState() => _AspirationDialogState();
}

class _AspirationDialogState extends State<_AspirationDialog> {
  late final _controller = TextEditingController(text: widget.current?.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(
        widget.current == null ? l10n.aspirations_new : l10n.aspirations_edit,
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 3,
        maxLines: 8,
        maxLength: 2000,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(hintText: l10n.aspirations_hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        ValueListenableBuilder(
          valueListenable: _controller,
          builder:
              (context, value, _) => TextButton(
                onPressed:
                    value.text.trim().isEmpty
                        ? null
                        : () => Navigator.of(context).pop(value.text),
                child: Text(l10n.save),
              ),
        ),
      ],
    );
  }
}
