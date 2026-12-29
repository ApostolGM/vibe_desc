import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class HotkeyBinding {
  final int keyId;
  final bool ctrl;
  final bool shift;
  final bool alt;
  final bool meta;

  const HotkeyBinding(
    this.keyId, {
    this.ctrl = false,
    this.shift = false,
    this.alt = false,
    this.meta = false,
  });

  factory HotkeyBinding.of(
    LogicalKeyboardKey key, {
    bool ctrl = false,
    bool shift = false,
    bool alt = false,
    bool meta = false,
  }) =>
      HotkeyBinding(key.keyId, ctrl: ctrl, shift: shift, alt: alt, meta: meta);

  Map<String, dynamic> toJson() => {
        'keyId': keyId,
        'ctrl': ctrl,
        'shift': shift,
        'alt': alt,
        'meta': meta,
      };

  factory HotkeyBinding.fromJson(Map<String, dynamic> j) => HotkeyBinding(
        (j['keyId'] as num).toInt(),
        ctrl: j['ctrl'] as bool? ?? false,
        shift: j['shift'] as bool? ?? false,
        alt: j['alt'] as bool? ?? false,
        meta: j['meta'] as bool? ?? false,
      );

  LogicalKeyboardKey? get key => LogicalKeyboardKey.findKeyByKeyId(keyId);

  SingleActivator? toActivator() {
    final k = key;
    if (k == null) return null;
    return SingleActivator(k, control: ctrl, shift: shift, alt: alt, meta: meta);
  }

  String get label {
    final parts = <String>[];
    if (ctrl) parts.add('Ctrl');
    if (shift) parts.add('Shift');
    if (alt) parts.add('Alt');
    if (meta) parts.add('Meta');
    final k = key;
    var name = k?.keyLabel ?? '';
    if (name.isEmpty || name.length > 12) name = k?.debugName ?? 'Key$keyId';
    parts.add(name);
    return parts.join('+');
  }

  bool sameAs(HotkeyBinding o) =>
      keyId == o.keyId &&
      ctrl == o.ctrl &&
      shift == o.shift &&
      alt == o.alt &&
      meta == o.meta;

  static bool _isModifier(LogicalKeyboardKey k) =>
      k == LogicalKeyboardKey.control ||
      k == LogicalKeyboardKey.controlLeft ||
      k == LogicalKeyboardKey.controlRight ||
      k == LogicalKeyboardKey.shift ||
      k == LogicalKeyboardKey.shiftLeft ||
      k == LogicalKeyboardKey.shiftRight ||
      k == LogicalKeyboardKey.alt ||
      k == LogicalKeyboardKey.altLeft ||
      k == LogicalKeyboardKey.altRight ||
      k == LogicalKeyboardKey.meta ||
      k == LogicalKeyboardKey.metaLeft ||
      k == LogicalKeyboardKey.metaRight;

  static HotkeyBinding? fromKeyEvent(KeyEvent e) {
    final k = e.logicalKey;
    if (_isModifier(k)) return null;
    return HotkeyBinding(
      k.keyId,
      ctrl: HardwareKeyboard.instance.isControlPressed,
      shift: HardwareKeyboard.instance.isShiftPressed,
      alt: HardwareKeyboard.instance.isAltPressed,
      meta: HardwareKeyboard.instance.isMetaPressed,
    );
  }
}

enum HotkeyAction {
  newCard,
  newWorkspace,
  linkMode,
  settings,
  snapToggle,
  group,
  ungroup,
  deleteSelection,
  clearCanvas,
  toggleFullscreen,
  search,
}

extension HotkeyActionInfo on HotkeyAction {
  String get title {
    switch (this) {
      case HotkeyAction.newCard:
        return 'Новая карточка';
      case HotkeyAction.newWorkspace:
        return 'Новое пространство';
      case HotkeyAction.linkMode:
        return 'Линк-мод';
      case HotkeyAction.settings:
        return 'Настройки / выйти из линк-мода';
      case HotkeyAction.snapToggle:
        return 'Выравнивание (вкл/выкл)';
      case HotkeyAction.group:
        return 'Сгруппировать';
      case HotkeyAction.ungroup:
        return 'Разгруппировать';
      case HotkeyAction.deleteSelection:
        return 'Удалить выделенное';
      case HotkeyAction.clearCanvas:
        return 'Очистить холст';
      case HotkeyAction.toggleFullscreen:
        return 'Полноэкранный режим';
      case HotkeyAction.search:
        return 'Поиск карточек';
    }
  }

  HotkeyBinding get defaultBinding {
    switch (this) {
      case HotkeyAction.newCard:
        return HotkeyBinding.of(LogicalKeyboardKey.keyN, ctrl: true);
      case HotkeyAction.newWorkspace:
        return HotkeyBinding.of(LogicalKeyboardKey.keyN,
            ctrl: true, shift: true);
      case HotkeyAction.linkMode:
        return HotkeyBinding.of(LogicalKeyboardKey.keyL, ctrl: true);
      case HotkeyAction.settings:
        return HotkeyBinding.of(LogicalKeyboardKey.escape);
      case HotkeyAction.snapToggle:
        return HotkeyBinding.of(LogicalKeyboardKey.keyS,
            ctrl: true, shift: true);
      case HotkeyAction.group:
        return HotkeyBinding.of(LogicalKeyboardKey.keyG, ctrl: true);
      case HotkeyAction.ungroup:
        return HotkeyBinding.of(LogicalKeyboardKey.keyG,
            ctrl: true, shift: true);
      case HotkeyAction.deleteSelection:
        return HotkeyBinding.of(LogicalKeyboardKey.delete);
      case HotkeyAction.clearCanvas:
        return HotkeyBinding.of(LogicalKeyboardKey.delete,
            ctrl: true, shift: true);
      case HotkeyAction.toggleFullscreen:
        return HotkeyBinding.of(LogicalKeyboardKey.f11);
      case HotkeyAction.search:
        return HotkeyBinding.of(LogicalKeyboardKey.keyF, ctrl: true);
    }
  }
}