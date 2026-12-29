import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'shared/theme.dart';
import 'features/settings/settings_store.dart';
import 'features/storage/storage.dart';
import 'features/workspace/workspace_store.dart';
import 'features/workspace/workspace_screen.dart';

class VibeDescApp extends StatelessWidget {
  final Storage storage;
  const VibeDescApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<Storage>.value(value: storage),
        ChangeNotifierProvider(
          create: (_) => SettingsStore(storage)..init(),
        ),
        ChangeNotifierProvider(
          create: (ctx) =>
              WorkspaceStore(storage, ctx.read<SettingsStore>())..init(),
        ),
      ],
      child: Builder(
        builder: (context) {
          final settings = context.watch<SettingsStore>();
          final wsThemeId = context.select<WorkspaceStore, String?>(
            (s) => s.activeWorkspace?.themeId,
          );
          final effectiveId = wsThemeId ?? settings.themeId;
          final theme = settings.themeById(effectiveId);
          return MaterialApp(
            title: 'Vibe Desc',
            theme: buildThemeData(theme),
            themeAnimationDuration: const Duration(milliseconds: 80),
            debugShowCheckedModeBanner: false,
            home: const WorkspaceScreen(),
          );
        },
      ),
    );
  }
}