import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../shared/theme.dart';
import '../storage/storage.dart';
import 'hotkey.dart';

class SettingsStore extends ChangeNotifier {
  final Storage storage;
  SettingsStore(this.storage);

  String _themeId = 'original';
  bool _snapEnabled = true;
  final Map<HotkeyAction, HotkeyBinding> _hotkeys = {};

  String get themeId => _themeId;
  VibeTheme get theme => VibeTheme.byId(_themeId);
  bool get snapEnabled => _snapEnabled;

  HotkeyBinding bindingFor(HotkeyAction a) => _hotkeys[a] ?? a.defaultBinding;

  Future<void> init() async {
    for (final a in HotkeyAction.values) {
      _hotkeys[a] = a.defaultBinding;
    }
    final data = await storage.loadSettings();
    _themeId = data['themeId'] ?? _themeId;
    _snapEnabled = (data['snapEnabled'] ?? 'true') == 'true';
    final raw = data['hotkeys'];
    if (raw != null) {
      try {
        final hk = jsonDecode(raw) as Map<String, dynamic>;
        for (final a in HotkeyAction.values) {
          final item = hk[a.name] as Map<String, dynamic>?;
          if (item != null) _hotkeys[a] = HotkeyBinding.fromJson(item);
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  void setTheme(String id) {
    if (_themeId == id) return;
    _themeId = id;
    storage.saveSetting('themeId', id);
    notifyListeners();
  }

  void setSnapEnabled(bool v) {
    if (_snapEnabled == v) return;
    _snapEnabled = v;
    storage.saveSetting('snapEnabled', v.toString());
    notifyListeners();
  }

  HotkeyAction? findConflict(HotkeyAction action, HotkeyBinding binding) {
    for (final e in _hotkeys.entries) {
      if (e.key != action && e.value.sameAs(binding)) return e.key;
    }
    return null;
  }

  void setHotkey(HotkeyAction action, HotkeyBinding binding) {
    _hotkeys[action] = binding;
    _saveHotkeys();
    notifyListeners();
  }

  void resetHotkeys() {
    for (final a in HotkeyAction.values) {
      _hotkeys[a] = a.defaultBinding;
    }
    _saveHotkeys();
    notifyListeners();
  }

  void _saveHotkeys() {
    final map = {
      for (final e in _hotkeys.entries) e.key.name: e.value.toJson(),
    };
    storage.saveSetting('hotkeys', jsonEncode(map));
  }
}