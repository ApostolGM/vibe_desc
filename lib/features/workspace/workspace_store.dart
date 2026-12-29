import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import '../cards/card_model.dart';
import '../cards/card_status.dart';
import '../cards/card_type_model.dart';
import '../links/link_model.dart';
import '../settings/settings_store.dart';
import '../settings/sound_service.dart';
import '../storage/storage.dart';
import '../storage/workspace_transfer.dart';
import 'workspace_model.dart';

class WorkspaceStore extends ChangeNotifier {
  final Storage storage;
  final SettingsStore settings;
  WorkspaceStore(this.storage, this.settings);

  final List<WorkspaceModel> _workspaces = [];
  String? _activeId;

  final Map<String, CardModel> _cards = {};
  List<LinkModel> _links = [];
  final Map<String, int> _descendantCounts = {};
  List<CardTypeModel> _cardTypes = [];

  bool _linkMode = false;
  String? _linkSourceId;
  final Set<String> _selected = {};

  int _revision = 0;
  int _dataRevision = 0;
  int get revision => _revision;
  int get dataRevision => _dataRevision;

  Size _viewportSize = Size.zero;
  Size get viewportSize => _viewportSize;

  Timer? _saveTimer;
  Timer? _reloadTimer;
  final Set<String> _dirtyCards = {};
  final Map<String, Offset> _pendingTreeShift = {};
  bool _dirtyWorkspace = false;

  Offset get cameraOffset => activeWorkspace?.cameraOffset ?? Offset.zero;
  double get cameraZoom => activeWorkspace?.cameraZoom ?? 1.0;

  List<WorkspaceModel> get workspaces => List.unmodifiable(_workspaces);
  String? get activeId => _activeId;
  bool get linkMode => _linkMode;
  String? get linkSourceId => _linkSourceId;
  Set<String> get selectedIds => Set.unmodifiable(_selected);
  bool isSelected(String id) => _selected.contains(id);
  List<CardTypeModel> get cardTypes => List.unmodifiable(_cardTypes);

  CardTypeModel? typeFor(String? typeId) {
    if (typeId == null) return null;
    for (final t in _cardTypes) {
      if (t.id == typeId) return t;
    }
    return null;
  }

  WorkspaceModel? get activeWorkspace {
    for (final w in _workspaces) {
      if (w.id == _activeId) return w;
    }
    return null;
  }

  Set<String> get hiddenCardIds {
    final hidden = <String>{};
    for (final c in _cards.values) {
      var p = c.parentId;
      var guard = 0;
      while (p != null && guard++ < 500) {
        final pc = _cards[p];
        if (pc == null) break;
        if (pc.collapsed) {
          hidden.add(c.id);
          break;
        }
        p = pc.parentId;
      }
    }
    return hidden;
  }

  List<CardModel> get visibleCards {
    final hidden = hiddenCardIds;
    return _cards.values.where((c) => !hidden.contains(c.id)).toList();
  }

  List<LinkModel> get visibleLinks {
    final hidden = hiddenCardIds;
    return _links
        .where((l) => _cards.containsKey(l.fromId) && _cards.containsKey(l.toId))
        .where((l) => !hidden.contains(l.fromId) && !hidden.contains(l.toId))
        .toList();
  }

  int descendantCount(String cardId) => _descendantCounts[cardId] ?? 0;

  void _notify({bool data = false}) {
    _revision++;
    if (data) _dataRevision++;
    notifyListeners();
  }

  Future<void> init() async {
    _cardTypes = await storage.loadCardTypes();
    _workspaces
      ..clear()
      ..addAll(await storage.loadWorkspaces());
    if (_workspaces.isEmpty) {
      final ws = WorkspaceModel(id: _newId(), name: 'Пространство 1');
      _workspaces.add(ws);
      await storage.saveWorkspace(ws);
    }
    _activeId = await storage.getActiveWorkspaceId();
    if (_activeId == null || !_workspaces.any((w) => w.id == _activeId)) {
      _activeId = _workspaces.first.id;
      await storage.setActiveWorkspaceId(_activeId!);
    }
    await _loadSpace();
    _notify(data: true);
  }

  Future<void> _loadSpace() async {
    _cards.clear();
    _links = [];
    _selected.clear();
    _linkSourceId = null;
    _descendantCounts.clear();
    _dirtyCards.clear();
    _pendingTreeShift.clear();
    final ws = activeWorkspace;
    if (ws == null) return;
    _links = await storage.loadLinks(ws.id);
    await _reloadVisibleCards();
  }

  Rect get _visibleWorldRect {
    final vs =
        _viewportSize == Size.zero ? const Size(1200, 800) : _viewportSize;
    final z = cameraZoom;
    final o = cameraOffset;
    final left = -o.dx / z;
    final top = -o.dy / z;
    final width = vs.width / z;
    final height = vs.height / z;
    final rect = Rect.fromLTWH(left, top, width, height);
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final hw = rect.width * 0.9;
    final hh = rect.height * 0.9;
    return Rect.fromLTRB(cx - hw, cy - hh, cx + hw, cy + hh);
  }

  Future<void> _reloadVisibleCards() async {
    final ws = activeWorkspace;
    if (ws == null) return;
    await _flush();
    final loaded = await storage.loadCards(
      ws.id,
      worldRect: _visibleWorldRect,
      limit: 50,
    );
    final ancestors =
        await storage.loadCardAncestors(ws.id, loaded.map((c) => c.id));
    final map = <String, CardModel>{};
    for (final c in loaded) {
      map[c.id] = c;
    }
    for (final c in ancestors) {
      map.putIfAbsent(c.id, () => c);
    }
    for (final id in _dirtyCards) {
      final c = _cards[id];
      if (c != null) map[id] = c;
    }
    _cards
      ..clear()
      ..addAll(map);
    await _refreshDescendantCounts();
    _notify();
  }

  Future<void> _refreshDescendantCounts() async {
    final ws = activeWorkspace;
    if (ws == null) return;
    _descendantCounts.clear();
    for (final c in _cards.values) {
      final cnt = await storage.countDescendants(ws.id, c.id);
      if (cnt > 0) _descendantCounts[c.id] = cnt;
    }
  }

  void reloadVisibleCardsNow() {
    _reloadTimer?.cancel();
    _reloadVisibleCards();
  }

  void _scheduleReload() {
    _reloadTimer?.cancel();
    _reloadTimer = Timer(const Duration(milliseconds: 60), () {
      _reloadVisibleCards();
    });
  }

  Future<void> createWorkspace() async {
    _saveTimer?.cancel();
    await _flush();
    final ws = WorkspaceModel(
      id: _newId(),
      name: 'Пространство ${_workspaces.length + 1}',
    );
    _workspaces.add(ws);
    _activeId = ws.id;
    _cards.clear();
    _links = [];
    _selected.clear();
    _linkSourceId = null;
    _descendantCounts.clear();
    _pendingTreeShift.clear();
    _dirtyCards.clear();
    _notify(data: true);
    await storage.saveWorkspace(ws);
    await storage.setActiveWorkspaceId(ws.id);
  }

  Future<void> selectWorkspace(String id) async {
    if (_activeId == id) return;
    _saveTimer?.cancel();
    await _flush();
    _activeId = id;
    await storage.setActiveWorkspaceId(id);
    await _loadSpace();
    _notify(data: true);
  }

  void createCard() => createCardWithType(null);

  void createCardWithType(String? typeId) {
    final ws = activeWorkspace;
    if (ws == null) return;
    final vs =
        _viewportSize == Size.zero ? const Size(1200, 800) : _viewportSize;
    final viewCenter = Offset(vs.width / 2, vs.height / 2);
    final worldCenter = (viewCenter - ws.cameraOffset) / ws.cameraZoom;
    var x = worldCenter.dx - 140;
    var y = worldCenter.dy - 40;
    var guard = 0;
    while (guard < 50 && _hasCardNear(x, y)) {
      x += 30;
      y += 30;
      guard++;
    }
    final type = typeFor(typeId);
    final card = CardModel(
      id: _newId(),
      x: x,
      y: y,
      width: 280,
      height: 80,
      text: type != null ? type.name : 'Карточка ${_cards.length + 1}',
      typeId: typeId,
    );
    _cards[card.id] = card;
    _markDirtyCard(card.id);
    SoundService.instance.play(Sfx.create);
    _notify(data: true);
  }

  void addCard(CardModel card) {
    _cards[card.id] = card;
    _markDirtyCard(card.id);
    _notify(data: true);
  }

  bool _hasCardNear(double x, double y) {
    for (final c in _cards.values) {
      if ((c.x - x).abs() < 15 && (c.y - y).abs() < 15) return true;
    }
    return false;
  }

  void moveCardTo(String cardId, Offset newPos) {
    final card = _cards[cardId];
    if (card == null) return;
    final dx = newPos.dx - card.x;
    final dy = newPos.dy - card.y;
    if (dx == 0 && dy == 0) return;
    final ids = <String>{cardId, ..._descendantsOf(cardId)};
    for (final c in _cards.values) {
      if (ids.contains(c.id)) {
        c.x += dx;
        c.y += dy;
        _markDirtyCard(c.id);
      }
    }
    if (descendantCount(cardId) > 0) {
      final prev = _pendingTreeShift[cardId] ?? Offset.zero;
      _pendingTreeShift[cardId] = prev + Offset(dx, dy);
    }
    _notify(data: true);
  }

  Set<String> descendantsOf(String id) => _descendantsOf(id);

  Set<String> _descendantsOf(String id) {
    final result = <String>{};
    final stack = <String>[id];
    while (stack.isNotEmpty) {
      final cur = stack.removeLast();
      for (final c in _cards.values) {
        if (c.parentId == cur && !result.contains(c.id)) {
          result.add(c.id);
          stack.add(c.id);
        }
      }
    }
    return result;
  }

  Offset snapPosition(String cardId, Offset raw) {
    if (!settings.snapEnabled) return raw;
    final self = _cards[cardId];
    if (self == null) return raw;

    final threshold = settings.snapThreshold;
    var x = raw.dx;
    var y = raw.dy;

    if (settings.snapToGrid && settings.snapGridStep > 0) {
      final grid = settings.snapGridStep;
      final gx = (x / grid).roundToDouble() * grid;
      final gy = (y / grid).roundToDouble() * grid;
      if ((gx - x).abs() < threshold) x = gx;
      if ((gy - y).abs() < threshold) y = gy;
    }

    if (settings.snapToObjects) {
      var bestDx = threshold;
      var bestDy = threshold;
      var dx = 0.0;
      var dy = 0.0;
      final hidden = hiddenCardIds;

      for (final c in _cards.values) {
        if (c.id == cardId) continue;
        if (hidden.contains(c.id)) continue;

        final otherXs = [
          c.x,
          c.x + c.width,
          if (settings.snapToCenters) c.x + c.width / 2,
        ];
        final selfXs = [
          x,
          x + self.width,
          if (settings.snapToCenters) x + self.width / 2,
        ];
        for (final ox in otherXs) {
          for (final sx in selfXs) {
            final d = ox - sx;
            if (d.abs() < bestDx) {
              bestDx = d.abs();
              dx = d;
            }
          }
        }
        final otherYs = [
          c.y,
          c.y + c.height,
          if (settings.snapToCenters) c.y + c.height / 2,
        ];
        final selfYs = [
          y,
          y + self.height,
          if (settings.snapToCenters) y + self.height / 2,
        ];
        for (final oy in otherYs) {
          for (final sy in selfYs) {
            final d = oy - sy;
            if (d.abs() < bestDy) {
              bestDy = d.abs();
              dy = d;
            }
          }
        }
      }
      if (bestDx < threshold) x += dx;
      if (bestDy < threshold) y += dy;
    }
    return Offset(x, y);
  }

  void resizeCard(String cardId, double newWidth, double newHeight) {
    final c = _cards[cardId];
    if (c == null) return;
    c.width = newWidth.clamp(100.0, 3000.0);
    c.height = newHeight.clamp(60.0, 3000.0);
    _markDirtyCard(cardId);
    _notify(data: true);
  }

  void updateCardText(String cardId, String text) {
    final c = _cards[cardId];
    if (c == null) return;
    c.text = text;
    _markDirtyCard(cardId);
    _notify(data: true);
  }

  void setCardStatus(String cardId, CardStatus? status) {
    final c = _cards[cardId];
    if (c == null) return;
    if (c.status == status) return;
    c.status = status;
    _markDirtyCard(cardId);
    SoundService.instance.play(Sfx.status);
    _notify(data: true);
  }

  void setCardType(String cardId, String? typeId) {
    final c = _cards[cardId];
    if (c == null) return;
    if (c.typeId == typeId) return;
    c.typeId = typeId;
    _markDirtyCard(cardId);
    _notify(data: true);
  }

  Future<void> setCardParent(String childId, String? parentId) async {
    final c = _cards[childId];
    if (c == null) return;
    if (parentId == null) {
      if (c.parentId == null) return;
      c.parentId = null;
      _markDirtyCard(childId);
    } else {
      if (c.parentId == parentId) return;
      _setParent(childId, parentId);
    }
    await _flush();
    await _refreshDescendantCounts();
    _notify(data: true);
  }

  void selectOnly(String id) {
    _selected
      ..clear()
      ..add(id);
    _notify();
  }

  void toggleSelect(String id) {
    if (!_selected.remove(id)) _selected.add(id);
    _notify();
  }

  void clearSelection() {
    if (_selected.isEmpty) return;
    _selected.clear();
    _notify();
  }

  void _setParent(String childId, String parentId) {
    if (childId == parentId) return;
    final desc = _descendantsOf(childId);
    if (desc.contains(parentId)) return;
    final c = _cards[childId];
    if (c == null) return;
    c.parentId = parentId;
    _markDirtyCard(childId);
  }

  Future<void> groupSelected() async {
    if (_selected.length < 2) return;
    final ids = _selected.where((id) => _cards.containsKey(id)).toList();
    if (ids.length < 2) return;
    final parentId = ids.first;
    for (final id in ids.skip(1)) {
      _setParent(id, parentId);
    }
    await _flush();
    await _refreshDescendantCounts();
    SoundService.instance.play(Sfx.group);
    _notify(data: true);
  }

  Future<void> ungroupSelected() async {
    for (final c in _cards.values) {
      if (_selected.contains(c.id)) {
        c.parentId = null;
        _markDirtyCard(c.id);
      }
    }
    await _flush();
    await _refreshDescendantCounts();
    SoundService.instance.play(Sfx.group);
    _notify(data: true);
  }

  void toggleCollapse(String cardId) {
    final c = _cards[cardId];
    if (c == null) return;
    c.collapsed = !c.collapsed;
    _markDirtyCard(cardId);
    _notify(data: true);
  }

  Future<void> tryGroupDrop(String cardId) async {
    final self = _cards[cardId];
    if (self == null) return;
    final cx = self.x + self.width / 2;
    final cy = self.y + self.height / 2;
    for (final c in _cards.values) {
      if (c.id == cardId) continue;
      if (cx >= c.x &&
          cx <= c.x + c.width &&
          cy >= c.y &&
          cy <= c.y + c.height) {
        _setParent(cardId, c.id);
        await _flush();
        await _refreshDescendantCounts();
        _notify(data: true);
        return;
      }
    }
  }

  Future<void> deleteCard(String id) async {
    final ws = activeWorkspace;
    if (ws == null) return;
    final ids = <String>{id};
    _dirtyCards.remove(id);
    _pendingTreeShift.remove(id);
    _cards.remove(id);
    _links.removeWhere((l) => l.fromId == id || l.toId == id);
    for (final c in _cards.values) {
      if (c.parentId == id) {
        c.parentId = null;
        _markDirtyCard(c.id);
      }
    }
    _selected.remove(id);
    SoundService.instance.play(Sfx.delete);
    _notify(data: true);
    await storage.deleteCards(ws.id, ids);
    await _refreshDescendantCounts();
  }

  Future<void> deleteSelected() async {
    if (_selected.isEmpty) return;
    final ws = activeWorkspace;
    if (ws == null) return;
    final ids = Set<String>.of(_selected);
    _dirtyCards.removeAll(ids);
    _pendingTreeShift.removeWhere((k, v) => ids.contains(k));
    _cards.removeWhere((k, v) => ids.contains(k));
    _links.removeWhere((l) => ids.contains(l.fromId) || ids.contains(l.toId));
    for (final c in _cards.values) {
      if (c.parentId != null && ids.contains(c.parentId)) {
        c.parentId = null;
        _markDirtyCard(c.id);
      }
    }
    _selected.clear();
    SoundService.instance.play(Sfx.delete);
    _notify(data: true);
    await storage.deleteCards(ws.id, ids);
    await _refreshDescendantCounts();
  }

  void deleteLink(String linkId) {
    final ws = activeWorkspace;
    if (ws == null) return;
    _links.removeWhere((l) => l.id == linkId);
    _notify(data: true);
    storage.deleteLink(ws.id, linkId);
  }

  void clearCanvas() {
    final ws = activeWorkspace;
    if (ws == null) return;
    _cards.clear();
    _links = [];
    _selected.clear();
    _linkSourceId = null;
    _descendantCounts.clear();
    _dirtyCards.clear();
    _pendingTreeShift.clear();
    _notify(data: true);
    storage.clearWorkspace(ws.id);
  }

  void toggleLinkMode() {
    _linkMode = !_linkMode;
    _linkSourceId = null;
    _selected.clear();
    SoundService.instance.play(Sfx.linkMode);
    _notify();
  }

  void cancelLinkSource() {
    if (_linkSourceId == null) return;
    _linkSourceId = null;
    _notify();
  }

  void handleCardTap(String cardId) {
    if (!_linkMode) return;
    if (_linkSourceId == null) {
      _linkSourceId = cardId;
      _notify();
      return;
    }
    if (_linkSourceId == cardId) {
      _linkSourceId = null;
      _notify();
      return;
    }
    _addLink(_linkSourceId!, cardId);
    _linkSourceId = null;
    _notify(data: true);
  }

  void _addLink(String fromId, String toId) {
    final ws = activeWorkspace;
    if (ws == null) return;
    for (final l in _links) {
      if (l.fromId == fromId && l.toId == toId) return;
    }
    final link = LinkModel(id: _newId(), fromId: fromId, toId: toId);
    _links.add(link);
    storage.saveLink(ws.id, link);
  }

  void setViewportSize(Size size) {
    if (size == _viewportSize) return;
    _viewportSize = size;
    _scheduleReload();
    _notify();
  }

  void panCamera(Offset delta) {
    final ws = activeWorkspace;
    if (ws == null) return;
    ws.cameraOffset += delta;
    _markDirtyWorkspace();
    _scheduleReload();
    _notify();
  }

  void zoomCameraAt(Offset screenPoint, double factor) {
    final ws = activeWorkspace;
    if (ws == null) return;
    final canvasPoint = (screenPoint - ws.cameraOffset) / ws.cameraZoom;
    final newZoom = (ws.cameraZoom * factor).clamp(0.25, 4.0);
    ws.cameraZoom = newZoom;
    ws.cameraOffset = screenPoint - canvasPoint * newZoom;
    _markDirtyWorkspace();
    _scheduleReload();
    _notify();
  }

  void centerCameraOn(Offset world) {
    final ws = activeWorkspace;
    if (ws == null) return;
    final vs =
        _viewportSize == Size.zero ? const Size(1200, 800) : _viewportSize;
    ws.cameraOffset =
        Offset(vs.width / 2, vs.height / 2) - world * ws.cameraZoom;
    _markDirtyWorkspace();
    _scheduleReload();
    _notify();
  }

  void setWorkspaceTheme(String? themeId) {
    final ws = activeWorkspace;
    if (ws == null) return;
    if (ws.themeId == themeId) return;
    ws.themeId = themeId;
    _markDirtyWorkspace();
    _notify();
  }

  Future<List<CardModel>> loadAllCardsForPicker() async {
    final ws = activeWorkspace;
    if (ws == null) return [];
    return storage.loadAllCards(ws.id);
  }

  Future<void> saveCardType(CardTypeModel type) async {
    await storage.saveCardType(type);
    _cardTypes = await storage.loadCardTypes();
    _notify();
  }

  Future<void> deleteCardType(String id) async {
    await storage.deleteCardType(id);
    for (final c in _cards.values) {
      if (c.typeId == id) {
        c.typeId = null;
        _markDirtyCard(c.id);
      }
    }
    await _flush();
    _cardTypes = await storage.loadCardTypes();
    _notify(data: true);
  }

  Future<String> exportActiveWorkspaceJson() async {
    final ws = activeWorkspace;
    if (ws == null) throw StateError('Нет активного пространства');
    final cards = await storage.loadAllCards(ws.id);
    final links = await storage.loadLinks(ws.id);
    final types = await storage.loadCardTypes();
    final map = exportWorkspaceToMap(ws, cards, links, types);
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(map);
  }

  Future<String> importWorkspaceJson(String jsonText) async {
    final parsed = parseWorkspaceImport(jsonText);
    final ws = WorkspaceModel(
      id: _newId(),
      name: parsed.name,
      cameraOffset: parsed.cameraOffset,
      cameraZoom: parsed.cameraZoom,
      themeId: parsed.themeId,
    );
    _saveTimer?.cancel();
    await _flush();
    await storage.saveWorkspace(ws);
    for (final c in parsed.cards) {
      await storage.saveCard(ws.id, c);
    }
    for (final l in parsed.links) {
      await storage.saveLink(ws.id, l);
    }
    final existingTypes = await storage.loadCardTypes();
    final existingIds = existingTypes.map((t) => t.id).toSet();
    for (final t in parsed.types) {
      if (!existingIds.contains(t.id)) {
        await storage.saveCardType(t);
      }
    }
    _workspaces.add(ws);
    _activeId = ws.id;
    _cardTypes = await storage.loadCardTypes();
    await storage.setActiveWorkspaceId(ws.id);
    await _loadSpace();
    _notify(data: true);
    return ws.name;
  }

  void _markDirtyCard(String id) {
    _dirtyCards.add(id);
    _scheduleSave();
  }

  void _markDirtyWorkspace() {
    _dirtyWorkspace = true;
    _scheduleSave();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), _flush);
  }

  Future<void> _flush() async {
    final ws = activeWorkspace;
    if (ws == null) return;
    if (_pendingTreeShift.isNotEmpty) {
      final shifts = Map<String, Offset>.of(_pendingTreeShift);
      _pendingTreeShift.clear();
      for (final e in shifts.entries) {
        await storage.translateDescendants(
            ws.id, e.key, e.value.dx, e.value.dy);
      }
    }
    if (_dirtyWorkspace) {
      _dirtyWorkspace = false;
      await storage.saveWorkspace(ws);
    }
    if (_dirtyCards.isNotEmpty) {
      final ids = Set<String>.of(_dirtyCards);
      _dirtyCards.clear();
      for (final id in ids) {
        final c = _cards[id];
        if (c != null) await storage.saveCard(ws.id, c);
      }
    }
  }

  static int _idSeq = 0;
  String _newId() => '${DateTime.now().microsecondsSinceEpoch}_${_idSeq++}';

  Future<void> flushPending() async {
    _saveTimer?.cancel();
    _saveTimer = null;
    await _flush();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _reloadTimer?.cancel();
    super.dispose();
  }
}