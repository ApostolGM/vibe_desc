import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibe_desc/features/cards/card_model.dart';
import 'package:vibe_desc/features/links/link_model.dart';
import 'package:vibe_desc/features/settings/hotkey.dart';
import 'package:vibe_desc/features/settings/settings_store.dart';
import 'package:vibe_desc/features/storage/local_sqlite_storage.dart';
import 'package:vibe_desc/features/workspace/workspace_model.dart';
import 'package:vibe_desc/features/workspace/workspace_store.dart';

void main() {
  late Directory oldCwd;
  late Directory tempDir;
  late LocalSqliteStorage storage;
  final disposables = <void Function()>[];

  setUp(() async {
    oldCwd = Directory.current;
    tempDir = Directory.systemTemp.createTempSync('vibe_desc_test_');
    Directory.current = tempDir;
    storage = LocalSqliteStorage();
    await storage.init();
  });

  tearDown(() async {
    for (final d in disposables) {
      try {
        d();
      } catch (_) {}
    }
    disposables.clear();
    await storage.close();
    Directory.current = oldCwd;
    try {
      tempDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  SettingsStore newSettings() {
    final s = SettingsStore(storage);
    disposables.add(s.dispose);
    return s;
  }

  Future<WorkspaceStore> newWorkspaceStore([SettingsStore? settings]) async {
    final s = settings ?? newSettings();
    final store = WorkspaceStore(storage, s);
    disposables.add(store.dispose);
    await store.init();
    return store;
  }

  group('snapPosition', () {
    test('grid snap near line, stays far', () async {
      final store = await newWorkspaceStore();
      store.addCard(CardModel(id: 'c1', x: 0, y: 0));
      expect(store.snapPosition('c1', const Offset(24, 24)),
          const Offset(25, 25));
      expect(store.snapPosition('c1', const Offset(12, 12)),
          const Offset(12, 12));
    });

    test('disabled returns raw', () async {
      final settings = newSettings();
      settings.setSnapEnabled(false);
      final store = await newWorkspaceStore(settings);
      store.addCard(CardModel(id: 'c1', x: 0, y: 0));
      expect(store.snapPosition('c1', const Offset(24, 24)),
          const Offset(24, 24));
    });

    test('snaps to other card edge', () async {
      final store = await newWorkspaceStore();
      store.addCard(CardModel(id: 'a', x: 100, y: 100, width: 200, height: 100));
      store.addCard(CardModel(id: 'b', x: 0, y: 0, width: 200, height: 100));
      expect(store.snapPosition('b', const Offset(299, 350)),
          const Offset(300, 350));
    });
  });

  group('groups', () {
    test('group, move together, collapse, ungroup', () async {
      final store = await newWorkspaceStore();
      store.addCard(CardModel(id: 'a', x: 0, y: 0));
      store.addCard(CardModel(id: 'b', x: 100, y: 100));
      store.addCard(CardModel(id: 'c', x: 500, y: 500));

      store.selectOnly('a');
      store.toggleSelect('b');
      store.groupSelected();

      final a = store.visibleCards.firstWhere((c) => c.id == 'a');
      final b = store.visibleCards.firstWhere((c) => c.id == 'b');
      final c = store.visibleCards.firstWhere((c) => c.id == 'c');

      expect(b.parentId, 'a');
      expect(store.descendantCount('a'), 1);

      store.toggleCollapse('a');
      expect(store.hiddenCardIds, contains('b'));
      expect(store.hiddenCardIds, isNot(contains('a')));
      store.toggleCollapse('a');
      expect(store.hiddenCardIds, isEmpty);

      store.moveCardTo('a', const Offset(10, 20));
      expect(a.x, 10);
      expect(a.y, 20);
      expect(b.x, 110);
      expect(b.y, 120);
      expect(c.x, 500);

      store.selectOnly('b');
      store.ungroupSelected();
      expect(b.parentId, isNull);
    });

    test('ctrl-drop groups under target', () async {
      final store = await newWorkspaceStore();
      store.addCard(CardModel(id: 'p', x: 0, y: 0));
      store.addCard(CardModel(id: 'c', x: 50, y: 0));
      store.tryGroupDrop('c');
      expect(
        store.visibleCards.firstWhere((c) => c.id == 'c').parentId,
        'p',
      );
    });
  });

  group('link mode and deletion', () {
    test('link mode creates one link, no self, no duplicates', () async {
      final store = await newWorkspaceStore();
      store.addCard(CardModel(id: 'a', x: 0, y: 0));
      store.addCard(CardModel(id: 'b', x: 100, y: 100));

      store.toggleLinkMode();
      store.handleCardTap('a');
      expect(store.linkSourceId, 'a');
      store.handleCardTap('a');
      expect(store.linkSourceId, isNull);

      store.handleCardTap('a');
      store.handleCardTap('b');
      expect(store.visibleLinks.length, 1);

      store.handleCardTap('a');
      store.handleCardTap('b');
      expect(store.visibleLinks.length, 1);

      store.handleCardTap('b');
      store.handleCardTap('a');
      expect(store.visibleLinks.length, 2);
    });

    test('delete selected removes links and orphans children', () async {
      final store = await newWorkspaceStore();
      store.addCard(CardModel(id: 'a', x: 0, y: 0));
      store.addCard(CardModel(id: 'b', x: 100, y: 100));

      store.toggleLinkMode();
      store.handleCardTap('a');
      store.handleCardTap('b');
      store.toggleLinkMode();

      store.selectOnly('a');
      store.toggleSelect('b');
      store.groupSelected();
      expect(store.visibleLinks.length, 1);

      store.selectOnly('a');
      store.deleteSelected();

      expect(store.visibleCards.any((c) => c.id == 'a'), false);
      expect(store.visibleCards.any((c) => c.id == 'b'), true);
      expect(store.visibleLinks, isEmpty);
      expect(store.visibleCards.firstWhere((c) => c.id == 'b').parentId, isNull);
    });

    test('clear canvas removes cards and links', () async {
      final store = await newWorkspaceStore();
      store.createCard();
      store.createCard();
      final ids = store.visibleCards.map((c) => c.id).toList();

      store.toggleLinkMode();
      store.handleCardTap(ids[0]);
      store.handleCardTap(ids[1]);

      store.clearCanvas();
      expect(store.visibleCards, isEmpty);
      expect(store.visibleLinks, isEmpty);
    });
  });

  group('camera', () {
    test('pan and zoom around cursor', () async {
      final store = await newWorkspaceStore();
      store.panCamera(const Offset(50, 60));
      expect(store.cameraOffset, const Offset(50, 60));

      store.zoomCameraAt(const Offset(100, 100), 2);
      expect(store.cameraZoom, 2);
      expect(store.cameraOffset, const Offset(0, 20));

      store.centerCameraOn(const Offset(10, 20));
      expect(store.cameraOffset, const Offset(580, 360));
    });

    test('camera is per workspace', () async {
      final store = await newWorkspaceStore();
      final id1 = store.activeId!;
      store.panCamera(const Offset(50, 60));

      store.createWorkspace();
      final id2 = store.activeId!;
      expect(id2, isNot(id1));
      expect(store.cameraOffset, Offset.zero);

      store.panCamera(const Offset(1, 2));
      store.selectWorkspace(id1);
      expect(store.cameraOffset, const Offset(50, 60));

      store.selectWorkspace(id2);
      expect(store.cameraOffset, const Offset(1, 2));
    });

    test('new card appears at camera view center', () async {
      final store = await newWorkspaceStore();
      store.setViewportSize(const Size(1000, 600));
      store.panCamera(const Offset(100, 50));
      store.createCard();

      final c = store.visibleCards.first;
      expect(c.x, 300);
      expect(c.y, 200);
    });
  });

  group('settings and hotkeys', () {
    test('hotkey conflict and reset', () {
      final s = newSettings();

      final conflict = s.findConflict(
        HotkeyAction.newCard,
        s.bindingFor(HotkeyAction.settings),
      );
      expect(conflict, HotkeyAction.settings);

      s.setHotkey(HotkeyAction.newCard, s.bindingFor(HotkeyAction.settings));
      expect(
        s.bindingFor(HotkeyAction.newCard).sameAs(
              s.bindingFor(HotkeyAction.settings),
            ),
        true,
      );

      s.resetHotkeys();
      expect(
        s.bindingFor(HotkeyAction.newCard).sameAs(
              HotkeyAction.newCard.defaultBinding,
            ),
        true,
      );
    });

    test('hotkey serialization', () {
      final b = HotkeyBinding.of(
        LogicalKeyboardKey.keyN,
        ctrl: true,
        shift: true,
      );
      final b2 = HotkeyBinding.fromJson(b.toJson());
      expect(b2.sameAs(b), true);
      expect(b.label, contains('Ctrl'));
      expect(b.label, contains('Shift'));
    });
  });

  group('models', () {
    test('card json roundtrip with parent/collapsed', () {
      final c = CardModel(
        id: '1',
        x: 1.5,
        y: 2.5,
        width: 300,
        height: 200,
        text: 'txt',
        parentId: 'p',
        collapsed: true,
      );
      final c2 = CardModel.fromJson(c.toJson());
      expect(c2.id, c.id);
      expect(c2.x, c.x);
      expect(c2.y, c.y);
      expect(c2.width, c.width);
      expect(c2.height, c.height);
      expect(c2.text, c.text);
      expect(c2.parentId, c.parentId);
      expect(c2.collapsed, c.collapsed);
    });

    test('workspace json roundtrip camera', () {
      final ws = WorkspaceModel(
        id: 'w',
        name: 'Пространство',
        cameraOffset: const Offset(10, 20),
        cameraZoom: 1.5,
      );
      ws.cards.add(CardModel(id: 'c', x: 0, y: 0));
      ws.links.add(LinkModel(id: 'l', fromId: 'c', toId: 'c2'));

      final ws2 = WorkspaceModel.fromJson(ws.toJson());
      expect(ws2.cameraOffset, const Offset(10, 20));
      expect(ws2.cameraZoom, 1.5);
      expect(ws2.cards.length, 1);
      expect(ws2.links.length, 1);
    });
  });

  group('misc', () {
    test('default workspace and card text are readable', () async {
      final store = await newWorkspaceStore();
      expect(store.workspaces.first.name, 'Пространство 1');

      store.createCard();
      final text = store.visibleCards.first.text;
      expect(text, startsWith('Карточка '));
      expect(text.contains('\uFFFD'), false);
    });

    test('createCard produces unique ids', () async {
      final store = await newWorkspaceStore();
      for (var i = 0; i < 100; i++) {
        store.createCard();
      }
      final ids = store.visibleCards.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('persists workspaces and settings', () async {
      final settings = newSettings();
      settings.setTheme('black');
      settings.setSnapEnabled(false);

      final store = await newWorkspaceStore(settings);
      store.addCard(CardModel(id: 'persist-1', x: 10, y: 20, text: 'Привет'));
      store.panCamera(const Offset(5, 6));

      await Future.delayed(const Duration(milliseconds: 400));

      final settings2 = newSettings();
      await settings2.init();
      expect(settings2.themeId, 'black');
      expect(settings2.snapEnabled, false);

      final store2 = await newWorkspaceStore(settings2);
      final card = store2.visibleCards
          .firstWhere((c) => c.id == 'persist-1');
      expect(card.text, 'Привет');
      expect(card.x, 10);
      expect(store2.cameraOffset, const Offset(5, 6));
    });
  });
}