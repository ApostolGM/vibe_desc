import 'package:flutter_test/flutter_test.dart';
import 'package:vibe_desc/features/cards/card_status.dart';
import 'package:vibe_desc/features/cards/card_type_model.dart';
import 'package:vibe_desc/features/links/link_model.dart';
import 'package:vibe_desc/features/workspace/workspace_model.dart';
import 'package:vibe_desc/features/storage/workspace_transfer.dart';

import '_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('export → parse roundtrip сохраняет карточки, связи, типы', () {
    final ws = WorkspaceModel(
      id: 'w1',
      name: 'Проект',
      cameraOffset: const Offset(10, 20),
      cameraZoom: 1.5,
      themeId: 'book',
    );
    final cards = [
      makeCard('c1', x: 1, y: 2, text: 'A', typeId: 't1')
        ..status = CardStatus.done,
      makeCard('c2', x: 30, y: 40, text: 'B', parentId: 'c1'),
    ];
    final links = [LinkModel(id: 'l1', fromId: 'c1', toId: 'c2')];
    final types = [CardTypeModel(id: 't1', name: 'Идея', isMain: true)];

    final map = exportWorkspaceToMap(ws, cards, links, types);
    final parsed = parseWorkspaceImport(jsonEncode(map));
    expect(parsed.name, 'Проект');
    expect(parsed.cameraZoom, 1.5);
    expect(parsed.themeId, 'book');
    expect(parsed.cards.length, 2);
    expect(parsed.cards.first.status, CardStatus.done);
    expect(parsed.cards.first.typeId, 't1');
    expect(parsed.cards[1].parentId, 'c1');
    expect(parsed.links.single.fromId, 'c1');
    expect(parsed.types.single.isMain, true);
  });

  test('импорт в стор создаёт новое пространство и недостающие типы', () async {
    final mem = MemStorage();
    final store = await makeStore(mem);
    store.addCard(makeCard('orig'));
    await store.flushPending();

    final ws = store.activeWorkspace!;
    final json = await store.exportActiveWorkspaceJson();
    // очистим типы в хранилище, чтобы проверить автосоздание
    mem.types.clear();
    final newName = await store.importWorkspaceJson(json);
    expect(newName, ws.name);
    expect(store.workspaces.length, 2);
    expect(store.activeWorkspace!.name, ws.name);
  });

  test('неподдерживаемая схема → FormatException', () {
    expect(
      () => parseWorkspaceImport('{"schema":"other/9"}'),
      throwsFormatException,
    );
  });
}