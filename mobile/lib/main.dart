import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'app.dart';
import 'core/state/app_providers.dart';
import 'core/storage/local_db.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await LocalDb.open();
  runApp(
    ProviderScope(
      overrides: [localDbProvider.overrideWithValue(db)],
      child: const TradeCoreApp(),
    ),
  );
}
