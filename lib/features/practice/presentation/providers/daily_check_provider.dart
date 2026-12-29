import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/storage/storage_keys.dart';
import 'package:flutter_pecha/core/storage/storage_service.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/practice/domain/daily_check_log.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The user's ticks, kept on this device per account: the server has no
/// record of single practices done in a routine.
class DailyCheckNotifier extends StateNotifier<AsyncValue<DailyCheckLog>> {
  DailyCheckNotifier(this._storage, {required String? userId})
    : _key = StorageKeys.dailyCheckFor(userId),
      super(const AsyncValue.loading()) {
    load();
  }

  final StorageService _storage;
  final String _key;

  Future<void> load() async {
    final loaded = await AsyncValue.guard(
      () async => DailyCheckLog.decode(await _storage.get<String>(_key)),
    );
    if (mounted) state = loaded;
  }

  /// False when it could not be saved; the tick then goes back. A log that
  /// failed to load is never written over.
  Future<bool> toggle(String key, {required Set<String> routineKeys}) async {
    final before = state.valueOrNull;
    if (before == null || state.hasError) return false;
    final after = before.toggled(
      key,
      day: DateTime.now(),
      routineKeys: routineKeys,
    );
    state = AsyncValue.data(after);
    var saved = false;
    try {
      saved = await _storage.set<String>(_key, after.encode());
    } catch (_) {}
    if (!saved && mounted) state = AsyncValue.data(before);
    return saved;
  }
}

final dailyCheckProvider =
    StateNotifierProvider<DailyCheckNotifier, AsyncValue<DailyCheckLog>>((ref) {
      final userId = ref.watch(userProvider.select((state) => state.user?.id));
      return DailyCheckNotifier(
        ref.watch(storageServiceProvider),
        userId: userId,
      );
    });
