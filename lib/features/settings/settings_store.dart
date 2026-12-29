import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../shared/theme.dart';
import '../storage/storage.dart';
import 'hotkey.dart';
import 'sound_service.dart';

class SettingsStore extends ChangeNotifier {
  final Storage storage;
  SettingsStore(this.storage);

  String _themeId = 'original';
  bool _snapEnabled = true;

  bool _snapToGrid = true;
  bool _snapToObjects = true;
  bool _snapToCenters = true;
  double _snapGridStep = 25.0;
  double _snapThreshold = 2.0;

  bool _soundEnabled = true;
  bool _animationsEnabled = true;

  final Map<HotkeyAction, HotkeyBinding> _hotkeys = {};
  final Map<String, VibeTheme> _customThemes = {};

  String get themeId => _themeId;
  VibeTheme get theme => themeById(_themeId);
  bool get snapEnabled => _snapEnabled;

  bool get snapToGrid => _snapToGrid;
  bool get snapToObjects => _snapToObjects;
  bool get snapToCenters => _snapToCenters;
  double get snapGridStep => _snapGridStep;
  double get snapThreshold => _snapThreshold;

  bool get soundEnabled => _soundEnabled;
  bool get animationsEnabled => _animationsEnabled;

  List<VibeTheme> get allThemes => [
        ...VibeTheme.all,
        ..._customThemes.values,
      ];

  bool themeExists(String id) =>
      VibeTheme.all.any((t) => t.id == id) || _customThemes.containsKey(id);

  VibeTheme themeById(String id) {
    for (final t in VibeTheme.all) {
      if (t.id == id) return t;
    }
    return _customThemes[id] ?? VibeTheme.original;
  }

  HotkeyBinding bindingFor(HotkeyAction a) => _hotkeys[a] ?? a.defaultBinding;

  Future<void> init() async {
    for (final a in HotkeyAction.values) {
      _hotkeys[a] = a.defaultBinding;
    }
    final data = await storage.loadSettings();
    _themeId = data['themeId'] ?? _themeId;
    _snapEnabled = (data['snapEnabled'] ?? 'true') == 'true';
    _snapToGrid = (data['snapToGrid'] ?? 'true') == 'true';
    _snapToObjects = (data['snapToObjects'] ?? 'true') == 'true';
    _snapToCenters = (data['snapToCenters'] ?? 'true') == 'true';
    _snapGridStep = double.tryParse(data['snapGridStep'] ?? '') ?? 25.0;
    _snapThreshold = double.tryParse(data['snapThreshold'] ?? '') ?? 2.0;

    _soundEnabled = (data['soundEnabled'] ?? 'true') == 'true';
    _animationsEnabled = (data['animationsEnabled'] ?? 'true') == 'true';

    final customRaw = data['customThemes'];
    if (customRaw != null) {
      try {
        final list = jsonDecode(customRaw) as List;
        for (final item in list) {
          final t = VibeTheme.fromJson(item as Map<String, dynamic>);
          _customThemes[t.id] = t;
        }
      } catch (_) {}
    }

    if (!themeExists(_themeId)) _themeId = 'original';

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

    SoundService.instance.enabled = _soundEnabled;
    notifyListeners();
  }

  void setTheme(String id) {
    if (!themeExists(id)) id = 'original';
    if (_themeId == id) return;
    _themeId = id;
    storage.saveSetting('themeId', id);
    notifyListeners();
  }

  Future<void> saveCustomTheme(VibeTheme t) async {
    _customThemes[t.id] = t;
    await _saveCustomThemes();
    notifyListeners();
  }

  Future<void> deleteCustomTheme(String id) async {
    if (!_customThemes.containsKey(id)) return;
    _customThemes.remove(id);
    if (_themeId == id) {
      _themeId = 'original';
      storage.saveSetting('themeId', _themeId);
    }
    await _saveCustomThemes();
    notifyListeners();
  }

  Future<void> _saveCustomThemes() async {
    final list = _customThemes.values.map((t) => t.toJson()).toList();
    await storage.saveSetting('customThemes', jsonEncode(list));
  }

  void setSnapEnabled(bool v) {
    if (_snapEnabled == v) return;
    _snapEnabled = v;
    storage.saveSetting('snapEnabled', v.toString());
    notifyListeners();
  }

  void setSnapToGrid(bool v) {
    if (_snapToGrid == v) return;
    _snapToGrid = v;
    storage.saveSetting('snapToGrid', v.toString());
    notifyListeners();
  }

  void setSnapToObjects(bool v) {
    if (_snapToObjects == v) return;
    _snapToObjects = v;
    storage.saveSetting('snapToObjects', v.toString());
    notifyListeners();
  }

  void setSnapToCenters(bool v) {
    if (_snapToCenters == v) return;
    _snapToCenters = v;
    storage.saveSetting('snapToCenters', v.toString());
    notifyListeners();
  }

  void setSnapGridStep(double v) {
    if (_snapGridStep == v) return;
    _snapGridStep = v;
    storage.saveSetting('snapGridStep', v.toString());
    notifyListeners();
  }

  void setSnapThreshold(double v) {
    final clamped = v.clamp(1.0, 16.0);
    if (_snapThreshold == clamped) return;
    _snapThreshold = clamped;
    storage.saveSetting('snapThreshold', clamped.toString());
    notifyListeners();
  }

  void setSoundEnabled(bool v) {
    if (_soundEnabled == v) return;
    _soundEnabled = v;
    SoundService.instance.enabled = v;
    storage.saveSetting('soundEnabled', v.toString());
    notifyListeners();
  }

  void setAnimationsEnabled(bool v) {
    if (_animationsEnabled == v) return;
    _animationsEnabled = v;
    storage.saveSetting('animationsEnabled', v.toString());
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