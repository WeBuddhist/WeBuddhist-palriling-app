import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/brand/brand.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/widgets/error_state_widget.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_events_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/utils/connect_event_filter_utils.dart';
import 'package:flutter_pecha/features/connect/presentation/widgets/connect_event_card.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// [events] split into those still to come, soonest first, and those over at
/// [now], latest first. One without dates counts as still to come.
({List<GroupEvent> upcoming, List<GroupEvent> past}) splitEvents(
  List<GroupEvent> events,
  DateTime now,
) {
  final farAway = DateTime.utc(9999);
  DateTime startOf(GroupEvent event) =>
      event.occurrenceDate ?? event.startDate ?? farAway;
  DateTime endOf(GroupEvent event) => event.endDate ?? startOf(event);

  final upcoming = <GroupEvent>[];
  final past = <GroupEvent>[];
  for (final event in events) {
    (event.isOverAt(now) ? past : upcoming).add(event);
  }
  return (
    upcoming: upcoming..sort((a, b) => startOf(a).compareTo(startOf(b))),
    past: past..sort((a, b) => endOf(b).compareTo(endOf(a))),
  );
}

/// The community's events, upcoming and past. A past event's page plays its
/// replays. With [spaceId] they are that space's; without one, those of the
/// spaces the user joined.
class CommunityEventsScreen extends ConsumerWidget {
  const CommunityEventsScreen({super.key, this.spaceId = Brand.spaceId});

  final String spaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          scrolledUnderElevation: 0,
          title: Text(l10n.connect_tab_events),
          bottom: TabBar(
            labelStyle: context.tabLabelStyle(
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            tabs: [Tab(text: l10n.events_upcoming), Tab(text: l10n.events_past)],
          ),
        ),
        body: SafeArea(
          child:
              spaceId.isEmpty ? _joinedSpaces(context, ref) : _space(ref),
        ),
      ),
    );
  }

  Widget _space(WidgetRef ref) {
    final provider = groupEventsProvider(spaceId);
    Future<void> refresh() async {
      ref.invalidate(provider);
      await ref.read(provider.future);
    }

    return ref
        .watch(provider)
        .when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _EventsError(error: error, onRetry: refresh),
          data:
              (result) => result.fold(
                (failure) => _EventsError(error: failure, onRetry: refresh),
                (page) => _EventsTabs(events: page.events, onRefresh: refresh),
              ),
        );
  }

  Widget _joinedSpaces(BuildContext context, WidgetRef ref) {
    final provider = myConnectEventsProvider(ConnectEventFormatFilter.all);
    final state = ref.watch(provider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) ref.read(provider.notifier).ensureLoaded();
    });

    if (state.events.isEmpty) {
      final error = state.error;
      if (error != null) {
        return _EventsError(
          error: error,
          onRetry: ref.read(provider.notifier).retry,
        );
      }
      if (!state.hasLoaded) {
        return const Center(child: CircularProgressIndicator());
      }
    }
    return _EventsTabs(
      events: state.events,
      onRefresh: ref.read(provider.notifier).refresh,
      onLoadMore:
          state.hasMore && !state.isLoadingMore && state.error == null
              ? ref.read(provider.notifier).loadMore
              : null,
      isLoadingMore: state.isLoadingMore,
    );
  }
}

class _EventsError extends StatelessWidget {
  const _EventsError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: ErrorStateWidget(
        error: error,
        customMessage: context.l10n.group_events_load_error,
        onRetry: onRetry,
      ),
    ),
  );
}

class _EventsTabs extends StatelessWidget {
  const _EventsTabs({
    required this.events,
    required this.onRefresh,
    this.onLoadMore,
    this.isLoadingMore = false,
  });

  final List<GroupEvent> events;
  final Future<void> Function() onRefresh;

  /// Null when there is nothing more to load, or it is loading.
  final VoidCallback? onLoadMore;
  final bool isLoadingMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (:upcoming, :past) = splitEvents(events, DateTime.now());
    return TabBarView(
      children: [
        _list(upcoming, l10n.connect_my_empty_events_title),
        _list(past, l10n.events_past_empty),
      ],
    );
  }

  Widget _list(List<GroupEvent> items, String emptyMessage) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: items.length + 1,
        itemBuilder: (context, index) {
          if (index < items.length) {
            return ConnectEventCard(event: items[index], source: 'events');
          }
          // The end of the list is on screen: a page may still hold events
          // for this tab, also when it has none yet.
          final loadMore = onLoadMore;
          if (loadMore != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) loadMore();
            });
          }
          if (loadMore != null || isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (items.isNotEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.fromLTRB(32, 120, 32, 0),
            child: Text(
              emptyMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18),
            ),
          );
        },
      ),
    );
  }
}
