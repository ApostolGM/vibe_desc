import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:vibe_desc/features/settings/settings_store.dart';
import 'package:vibe_desc/features/storage/storage.dart';
import 'package:vibe_desc/features/workspace/workspace_screen.dart';
import 'package:vibe_desc/features/workspace/workspace_store.dart';
import 'package:vibe_desc/shared/theme.dart';

import '_test_helpers.dart';

Widget _wrap(
  Widget child,
  MemStorage storage,
  SettingsStore settings,
  WorkspaceStore store,
) {
  return MultiProvider(
    providers: [
      Provider<Storage>.value(value: storage),
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: store),
    ],
    child: MaterialApp(
      theme: buildThemeData(settings.theme),
      home: child,
    ),
  );
}

void main() {
  testWidgets('smoke: экран открывается, карточка создаётся', (tester) async {
    final storage = MemStorage();
    final settings = SettingsStore(storage);
    await settings.init();
    final store = WorkspaceStore(storage, settings);
    await store.init();

    await tester.pumpWidget(
      _wrap(const WorkspaceScreen(), storage, settings, store),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 200));

    expect(find.byType(WorkspaceScreen), findsOneWidget);

    store.createCard();
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(store.visibleCards.length, 1);

    // сбрасываем отложенные сохранения, чтобы не оставалось pending-таймеров
    await store.flushPending();
    await tester.pump();
  });

  testWidgets('smoke: клик по карточке выделяет', (tester) async {
    final storage = MemStorage();
    final settings = SettingsStore(storage);
    await settings.init();
    final store = WorkspaceStore(storage, settings);
    await store.init();

    store.addCard(makeCard('c1', x: 100, y: 100, text: 'Hello'));
    await store.flushPending();

    await tester.pumpWidget(
      _wrap(const WorkspaceScreen(), storage, settings, store),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 200));

    await tester.tapAt(const Offset(200, 150));
    await tester.pump(const Duration(milliseconds: 50));
    expect(store.isSelected('c1'), true);

    await store.flushPending();
    await tester.pump();
  });
}