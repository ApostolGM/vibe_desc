import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:vibe_desc/features/cards/card_model.dart';
import 'package:vibe_desc/features/cards/card_status.dart';
import 'package:vibe_desc/features/cards/card_type_model.dart';
import 'package:vibe_desc/features/links/link_model.dart';
import 'package:vibe_desc/features/settings/settings_store.dart';
import 'package:vibe_desc/features/storage/local_sqlite_storage.dart';
import 'package:vibe_desc/features/workspace/workspace_model.dart';
import 'package:vibe_desc/features/workspace/workspace_store.dart';

import '_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WorkspaceStore: hiddenCardIds / collapsed', () {
    late WorkspaceStore store;

    setUp(() async => store = await makeStore(MemStorage()));

    test('свёрнутый родитель скрывает потомков', () async {
      store.addCard(makeCard('a'));
      store.addCard(makeCard('b', parentId: 'a'));
      store.addCard(makeCard('c', parentId: 'b'));
      store.toggleCollapse('b');
      final visible = store.visibleCards.map((c) => c.id).toSet();
      expect(visible.contains('a'), true);
      expect(visible.contains('b'), true);
      expect(visible.contains('c'), false);
    });

    test('разворот возвращает потомков', () async {
      store.addCard(makeCard('a'));
      store.addCard(makeCard('b', parentId: 'a'));
      store.toggleCollapse('a');
      expect(store.visibleCards.length, 1);
      store.toggleCollapse('a');
      expect(store.visibleCards.length, 2);
    });
  });

  group('WorkspaceStore: delete / каскад', () {
    late WorkspaceStore store;

    setUp(() async => store = await makeStore(MemStorage()));

    test('deleteCard удаляет связи и снимает parentId у детей', () async {
      store.addCard(makeCard('a'));
      store.addCard(makeCard('b', parentId: 'a'));
      store.addCard(makeCard('c'));
      store.toggleLinkMode();
      store.handleCardTap('a');
      store.handleCardTap('c');
      expect(store.visibleLinks.length, 1);
      await store.deleteCard('a');
      final ids = store.visibleCards.map((c) => c.id).toSet();
      expect(ids.contains('a'), false);
      expect(ids.contains('b'), true);
      expect(store.visibleCards.firstWhere((c) => c.id == 'b').parentId, isNull);
      expect(store.visibleLinks, isEmpty);
    });

    test('deleteSelected удаляет несколько', () async {
      store.addCard(makeCard('a'));
      store.addCard(makeCard('b'));
      store.addCard(makeCard('c'));
      store.toggleSelect('a');
      store.toggleSelect('b');
      await store.deleteSelected();
      final ids = store.visibleCards.map((c) => c.id).toSet();
      expect(ids, {'c'});
    });
  });

  group('WorkspaceStore: link mode', () {
    late WorkspaceStore store;

    setUp(() async {
      store = await makeStore(MemStorage());
      store.addCard(makeCard('a'));
      store.addCard(makeCard('b'));
    });

    test('создаёт связь между двумя карточками', () {
      store.toggleLinkMode();
      store.handleCardTap('a');
      store.handleCardTap('b');
      expect(store.visibleLinks.length, 1);
      final l = store.visibleLinks.single;
      expect(l.fromId, 'a');
      expect(l.toId, 'b');
    });

    test('дубликат связи не создаётся', () {
      store.toggleLinkMode();
      store.handleCardTap('a');
      store.handleCardTap('b');
      store.handleCardTap('a');
      store.handleCardTap('b');
      expect(store.visibleLinks.length, 1);
    });

    test('самосвязь невозможна', () {
      store.toggleLinkMode();
      store.handleCardTap('a');
      store.handleCardTap('a'); // сброс источника
      expect(store.visibleLinks, isEmpty);
      expect(store.linkSourceId, isNull);
    });

    test('повторный клик сбрасывает источник', () {
      store.toggleLinkMode();
      store.handleCardTap('a');
      store.handleCardTap('a');
      expect(store.linkSourceId, isNull);
    });

    test('toggleLinkMode сбрасывает источник и выделение', () {
      store.toggleSelect('a');
      store.toggleLinkMode();
      store.handleCardTap('a');
      store.toggleLinkMode();
      expect(store.linkMode, false);
      expect(store.linkSourceId, isNull);
      expect(store.selectedIds, isEmpty);
    });
  });

  group('WorkspaceStore: moveCardTo + потомки', () {
    late WorkspaceStore store;

    setUp(() async {
      store = await makeStore(MemStorage());
      store.addCard(makeCard('a', x: 0, y: 0));
      store.addCard(makeCard('b', x: 10, y: 10, parentId: 'a'));
    });

    test('сдвигает карточку и потомков', () {
      store.moveCardTo('a', const Offset(50, 50));
      final a = store.visibleCards.firstWhere((c) => c.id == 'a');
      final b = store.visibleCards.firstWhere((c) => c.id == 'b');
      expect(a.x, 50);
      expect(b.x, 60);
    });
  });

  group('WorkspaceStore: _flush при смене пространства (регресс)', () {
    test('несохранённые изменения не теряются', () async {
      final mem = MemStorage();
      final store = await makeStore(mem);
      final ws1 = store.activeWorkspace!.id;

      store.createCard();
      final cardId = store.visibleCards.single.id;
      store.moveCardTo(cardId, const Offset(500, 500));
      // тут же переключаемся, не дожидаясь дебаунса
      store.createWorkspace();
      await Future.delayed(const Duration(milliseconds: 350));
      // возвращаемся
      await store.selectWorkspace(ws1);
      final saved = store.visibleCards.firstWhere((c) => c.id == cardId);
      expect(saved.x, 500);
      expect(saved.y, 500);
    });
  });

  group('LocalSqliteStorage (реальный SQLite)', () {
    late Directory tmp;
    late LocalSqliteStorage storage;

    setUp(() async {
      sqfliteFfiInit();
      tmp = await Directory.systemTemp.createTemp('vibe_desc_test_');
      storage = LocalSqliteStorage(baseDir: tmp);
      await storage.init();
    });

    tearDown(() async {
      await storage.close();
      await tmp.delete(recursive: true);
    });

    test('workspace roundtrip с themeId', () async {
      final ws = WorkspaceModel(
        id: 'w1',
        name: 'Работа',
        cameraOffset: const Offset(10, 20),
        cameraZoom: 1.5,
        themeId: 'book',
      );
      await storage.saveWorkspace(ws);
      final loaded = await storage.loadWorkspaces();
      expect(loaded.single.themeId, 'book');
      expect(loaded.single.cameraZoom, 1.5);
    });

    test('card roundtrip со status nullable и typeId', () async {
      await storage.saveWorkspace(WorkspaceModel(id: 'w', name: 'w'));
      final c = makeCard('c', typeId: 't');
      c.status = CardStatus.inProgress;
      await storage.saveCard('w', c);

      final loaded = await storage.loadCards('w');
      expect(loaded.single.status, CardStatus.inProgress);
      expect(loaded.single.typeId, 't');

      c.status = null;
      await storage.saveCard('w', c);
      final loaded2 = await storage.loadCards('w');
      expect(loaded2.single.status, isNull);
    });

    test('card type roundtrip с isMain', () async {
      final t = CardTypeModel(
        id: 't1',
        name: 'Идея',
        iconRef: 'svg:assets/icons/bulb.svg',
        isMain: true,
        tintable: false,
      );
      await storage.saveCardType(t);
      final loaded = (await storage.loadCardTypes()).single;
      expect(loaded.name, 'Идея');
      expect(loaded.isMain, true);
      expect(loaded.tintable, false);
      expect(loaded.iconRef, 'svg:assets/icons/bulb.svg');
    });

    test('deleteCards каскадно чистит связи и parent_id', () async {
      await storage.saveWorkspace(WorkspaceModel(id: 'w', name: 'w'));
      await storage.saveCard('w', makeCard('a'));
      await storage.saveCard('w', makeCard('b', parentId: 'a'));
      await storage.saveCard('w', makeCard('c'));
      await storage.saveLink('w', LinkModel(id: 'l1', fromId: 'a', toId: 'c'));
      await storage.deleteCards('w', {'a'});
      expect((await storage.loadCards('w')).any((c) => c.id == 'a'), false);
      expect((await storage.loadLinks('w')), isEmpty);
      final b = (await storage.loadCards('w')).firstWhere((c) => c.id == 'b');
      expect(b.parentId, isNull);
    });

    test('countDescendants и translateDescendants', () async {
      await storage.saveWorkspace(WorkspaceModel(id: 'w', name: 'w'));
      await storage.saveCard('w', makeCard('a', x: 0, y: 0));
      await storage.saveCard('w', makeCard('b', x: 10, y: 10, parentId: 'a'));
      await storage.saveCard('w', makeCard('c', x: 20, y: 20, parentId: 'b'));
      expect(await storage.countDescendants('w', 'a'), 2);
      await storage.translateDescendants('w', 'a', 100, 50);
      final all = await storage.loadCards('w');
      final byId = {for (final c in all) c.id: c};
      expect(byId['b']!.x, 110);
      expect(byId['c']!.y, 70);
    });

    test('settings roundtrip', () async {
      await storage.saveSetting('themeId', 'book');
      await storage.saveSetting('snapThreshold', '4');
      final s = await storage.loadSettings();
      expect(s['themeId'], 'book');
      expect(s['snapThreshold'], '4');
    });
  });

  group('LocalSqliteStorage: миграция v2 → v3', () {
    late Directory tmp;
    late String dbPath;

    setUp(() async {
      sqfliteFfiInit();
      tmp = await Directory.systemTemp.createTemp('vibe_desc_mig_');
      dbPath = p.join(tmp.path, 'data', 'vibe_desc.db');
      Directory(p.dirname(dbPath)).createSync(recursive: true);

      final db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE workspaces (
                id TEXT PRIMARY KEY, name TEXT NOT NULL,
                camera_x REAL NOT NULL DEFAULT 0, camera_y REAL NOT NULL DEFAULT 0,
                camera_zoom REAL NOT NULL DEFAULT 1,
                sort_order INTEGER NOT NULL DEFAULT 0, theme_id TEXT
              )
            ''');
            await db.execute('''
              CREATE TABLE cards (
                id TEXT PRIMARY KEY, workspace_id TEXT NOT NULL,
                x REAL NOT NULL, y REAL NOT NULL,
                width REAL NOT NULL, height REAL NOT NULL,
                text TEXT NOT NULL DEFAULT '', parent_id TEXT,
                collapsed INTEGER NOT NULL DEFAULT 0,
                type_id TEXT, status INTEGER
              )
            ''');
            await db.execute('''
              CREATE TABLE links (
                id TEXT PRIMARY KEY, workspace_id TEXT NOT NULL,
                from_id TEXT NOT NULL, to_id TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE app_state (key TEXT PRIMARY KEY, value TEXT NOT NULL)
            ''');
            await db.execute('''
              CREATE TABLE card_types (
                id TEXT PRIMARY KEY, name TEXT NOT NULL, icon_ref TEXT NOT NULL,
                accent_color INTEGER NOT NULL, bg_color INTEGER NOT NULL,
                text_color INTEGER NOT NULL,
                tintable INTEGER NOT NULL DEFAULT 1,
                sort_order INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.insert('card_types', {
              'id': 'old',
              'name': 'Old',
              'icon_ref': 'mat:description',
              'accent_color': 0xFF000000,
              'bg_color': 0xFF111111,
              'text_color': 0xFFFFFFFF,
            });
          },
        ),
      );
      await db.close();
    });

    tearDown(() async {
      await tmp.delete(recursive: true);
    });

    test('открытие через LocalSqliteStorage добавляет is_main', () async {
      final storage = LocalSqliteStorage(baseDir: tmp);
      await storage.init();
      final types = await storage.loadCardTypes();
      expect(types.length, 1);
      expect(types.single.isMain, false);
      await storage.close();
    });
  });
}