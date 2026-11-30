import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'storage/profile_store.dart';
import 'storage/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final root = await getApplicationSupportDirectory();
  runApp(
    ProviderScope(
      overrides: [
        profileStoreProvider.overrideWithValue(
          ProfileStore(root, const FlutterSecureStorage()),
        ),
      ],
      child: const App(),
    ),
  );
}
