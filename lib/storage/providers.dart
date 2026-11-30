import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database.dart';
import 'profile_store.dart';

// Overridden in main() with the app-support directory.
final profileStoreProvider = Provider<ProfileStore>(
  (ref) => throw UnimplementedError(),
);

class ActiveIdNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() => ref.read(profileStoreProvider).activeId();

  Future<void> set(String? id) async {
    final store = ref.read(profileStoreProvider);
    if (id != null) await store.setActive(id);
    state = AsyncData(id);
  }
}

final activeIdProvider = AsyncNotifierProvider<ActiveIdNotifier, String?>(
  ActiveIdNotifier.new,
);

final profilesProvider = FutureProvider(
  (ref) => ref.watch(profileStoreProvider).list(),
);

/// The active profile row, live; null when there is no profile yet.
final activeProfileProvider = StreamProvider<ProfileData?>((ref) async* {
  final id = await ref.watch(activeIdProvider.future);
  if (id == null) {
    yield null;
    return;
  }
  final db = await ref.read(profileStoreProvider).open(id);
  yield* db.select(db.profile).watchSingle();
});

/// A stored API key for (profileId, 'claude' | 'openai'); null when unset.
final apiKeyProvider = FutureProvider.family<String?, (String, String)>(
  (ref, arg) => ref
      .read(profileStoreProvider)
      .secure
      .read(key: apiKeyName(arg.$1, arg.$2)),
);
