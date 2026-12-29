import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/storage/storage_keys.dart';
import 'package:flutter_pecha/core/storage/storage_service.dart';
import 'package:flutter_pecha/features/aspirations/domain/aspiration.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// The user's aspirations, newest first. They stay on this device, one list
/// per account, and are never sent to the server or to analytics.
class AspirationsNotifier extends StateNotifier<AsyncValue<List<Aspiration>>> {
  AspirationsNotifier(this._storage, {required String? userId})
    : _key = StorageKeys.aspirationsFor(userId),
      super(const AsyncValue.loading()) {
    load();
  }

  final StorageService _storage;
  final String _key;

  Future<void> load() async {
    final loaded = await AsyncValue.guard(
      () async => Aspiration.decodeList(await _storage.get<String>(_key)),
    );
    if (mounted) state = loaded;
  }

  Future<bool> add(String text) => _change(
    (items) => [
      Aspiration(
        id: const Uuid().v4(),
        text: text.trim(),
        createdAt: DateTime.now(),
      ),
      ...items,
    ],
  );

  Future<bool> edit(String id, String text) =>
      _update(id, (item) => item.withText(text.trim()));

  Future<bool> setFulfilled(String id, bool fulfilled) => _update(
    id,
    (item) => item.withFulfilledAt(fulfilled ? DateTime.now() : null),
  );

  Future<bool> remove(String id) => _change(
    (items) => [
      for (final item in items)
        if (item.id != id) item,
    ],
  );

  Future<bool> _update(String id, Aspiration Function(Aspiration) change) =>
      _change(
        (items) => [
          for (final item in items) item.id == id ? change(item) : item,
        ],
      );

  /// False when it could not be saved; the list then stays as it was. A list
  /// that failed to load is never written over.
  Future<bool> _change(
    List<Aspiration> Function(List<Aspiration>) change,
  ) async {
    final before = state.valueOrNull;
    if (before == null || state.hasError) return false;
    final after = change(before);
    state = AsyncValue.data(after);
    var saved = false;
    try {
      saved = await _storage.set<String>(_key, Aspiration.encodeList(after));
    } catch (_) {}
    if (!saved && mounted) state = AsyncValue.data(before);
    return saved;
  }
}

final aspirationsProvider = StateNotifierProvider<
  AspirationsNotifier,
  AsyncValue<List<Aspiration>>
>((ref) {
  final userId = ref.watch(userProvider.select((state) => state.user?.id));
  return AspirationsNotifier(ref.watch(storageServiceProvider), userId: userId);
});
