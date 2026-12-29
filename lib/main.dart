import 'package:material_ui/material_ui.dart';
import 'app.dart';
import 'features/settings/sound_service.dart';
import 'features/storage/local_sqlite_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = LocalSqliteStorage();
  await storage.init();
  await SoundService.instance.init();
  runApp(VibeDescApp(storage: storage));
}