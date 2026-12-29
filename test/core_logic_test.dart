import 'package:flutter_test/flutter_test.dart';
import 'package:vibe_desc/features/cards/card_model.dart';
import 'package:vibe_desc/features/cards/card_status.dart';
import 'package:vibe_desc/features/cards/card_type_model.dart';
import 'package:vibe_desc/features/settings/settings_store.dart';
import 'package:vibe_desc/features/workspace/workspace_store.dart';
import 'package:vibe_desc/shared/theme.dart';
import 'dart:ui' show Offset, Brightness;
import '_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CardModel JSON', () {
    test('roundtrip с nullable status', () {
      final c = CardModel(
        id: 'c1',
        x: 1,
        y: 2,
        text: 't',
        parentId: 'p',
        collapsed: true,
        typeId: 'ty',
        status: CardStatus.done,
      );
      final back = CardModel.fromJson(c.toJson());
      expect(back.status, CardStatus.done);
      expect(back.typeId, 'ty');
      expect(back.collapsed, true);
    });

    test('status = null', () {
      final back = CardModel.fromJson(makeCard('c').toJson());
      expect(back.status, isNull);
    });
  });

  group('CardTypeModel JSON', () {
    test('isMain сериализуется', () {
      final t = CardTypeModel(
        id: 't',
        name: 'Идея',
        iconRef: 'mat:lightbulb',
        accentColor: 0xFF112233,
        isMain: true,
      );
      final back = CardTypeModel.fromJson(t.toJson());
      expect(back.isMain, true);
      expect(back.accentColor, 0xFF112233);
    });
  });

  group('snapPosition', () {
    late WorkspaceStore store;

    setUp(() async {
      store = await makeStore(MemStorage());
    });

    test('сетка', () {
      store.addCard(makeCard('a', x: 26, y: 26));
      final s = store.snapPosition('a', const Offset(24.5, 26));
      expect(s.dx, 25);
    });

    test('край карточки', () {
      store.addCard(makeCard('b', x: 100, y: 200));
      store.addCard(makeCard('a'));
      final s = store.snapPosition('a', const Offset(101, 0));
      expect(s.dx, 100);
    });

    test('центр карточки', () {
      store.addCard(makeCard('b', x: 100, y: 100));
      store.addCard(makeCard('a'));
      final s = store.snapPosition('a', const Offset(99, 0));
      expect(s.dx, 100);
    });

    test('выключено', () {
      store.settings.setSnapEnabled(false);
      store.addCard(makeCard('a'));
      const raw = Offset(13.7, 42.1);
      expect(store.snapPosition('a', raw), raw);
    });

    test('порог не срабатывает', () {
      store.addCard(makeCard('b', x: 100, y: 100));
      store.addCard(makeCard('a'));
      final s = store.snapPosition('a', const Offset(95, 95));
      expect(s.dx, isNot(100));
    });
  });

  group('SettingsStore', () {
    test('кастомная тема и персист', () async {
      final mem = MemStorage();
      final s = SettingsStore(mem);
      await s.init();
      await s.saveCustomTheme(VibeTheme(
        id: 'custom_1',
        name: 'Моя',
        brightness: Brightness.dark,
        gridStyle: GridStyle.dot,
        colors: VibeTheme.original.colors,
        isCustom: true,
      ));
      expect(s.themeExists('custom_1'), true);
      final s2 = SettingsStore(mem);
      await s2.init();
      expect(s2.themeById('custom_1').name, 'Моя');
    });

    test('snap-настройки персистятся', () async {
      final mem = MemStorage();
      final s = SettingsStore(mem);
      await s.init();
      s.setSnapToGrid(false);
      s.setSnapThreshold(6);
      s.setSnapGridStep(50);
      final s2 = SettingsStore(mem);
      await s2.init();
      expect(s2.snapToGrid, false);
      expect(s2.snapThreshold, 6);
      expect(s2.snapGridStep, 50);
    });
  });
}