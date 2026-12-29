import 'dart:ui';

import 'package:vibe_desc/features/cards/card_model.dart';
import 'package:vibe_desc/features/cards/card_type_model.dart';
import 'package:vibe_desc/features/links/link_model.dart';
import 'package:vibe_desc/features/settings/settings_store.dart';
import 'package:vibe_desc/features/storage/storage.dart';
import 'package:vibe_desc/features/workspace/workspace_model.dart';
import 'package:vibe_desc/features/workspace/workspace_store.dart';

class MemStorage implements Storage {
  final List<WorkspaceModel> workspaces = [];
  final Map<String, List<CardModel>> cards = {};
  final Map<String, List<LinkModel>> links = {};
  final List<CardTypeModel> types = [];
  final Map<String, String> settings = {};
  String? activeId;

  @override
  Future<void> init() async {}
  @override
  Future<void> close() async {}

  @override
  Future<List<WorkspaceModel>> loadWorkspaces() async => workspaces
      .map((w) => WorkspaceModel(
            id: w.id,
            name: w.name,
            cameraOffset: w.cameraOffset,
            cameraZoom: w.cameraZoom,
            themeId: w.themeId,
          ))
      .toList();

  @override
  Future<void> saveWorkspace(WorkspaceModel ws) async {
    final copy = WorkspaceModel(
      id: ws.id,
      name: ws.name,
      cameraOffset: ws.cameraOffset,
      cameraZoom: ws.cameraZoom,
      themeId: ws.themeId,
    );
    final i = workspaces.indexWhere((w) => w.id == ws.id);
    if (i >= 0) {
      workspaces[i] = copy;
    } else {
      workspaces.add(copy);
    }
  }

  @override
  Future<void> deleteWorkspace(String id) async {
    workspaces.removeWhere((w) => w.id == id);
    cards.remove(id);
    links.remove(id);
  }

  @override
  Future<String?> getActiveWorkspaceId() async => activeId;
  @override
  Future<void> setActiveWorkspaceId(String id) async => activeId = id;

  List<CardModel> _wsCards(String id) => cards.putIfAbsent(id, () => []);

  @override
  Future<List<CardModel>> loadCards(String workspaceId,
      {Rect? worldRect, int? limit}) async {
    var list = _wsCards(workspaceId);
    if (worldRect != null) {
      list = list
          .where((c) =>
              (c.x + c.width) >= worldRect.left &&
              c.x <= worldRect.right &&
              (c.y + c.height) >= worldRect.top &&
              c.y <= worldRect.bottom)
          .toList();
    }
    if (limit != null && list.length > limit) list = list.sublist(0, limit);
    return list.map(cloneCard).toList();
  }

  @override
  Future<List<CardModel>> loadAllCards(String workspaceId) async =>
      _wsCards(workspaceId).map(cloneCard).toList();

  @override
  Future<List<CardModel>> loadCardAncestors(
      String workspaceId, Iterable<String> ids) async {
    final all = _wsCards(workspaceId);
    final result = <String, CardModel>{};
    final queue = List<String>.from(ids);
    final seen = <String>{};
    while (queue.isNotEmpty) {
      final id = queue.removeLast();
      if (!seen.add(id)) continue;
      CardModel? c;
      for (final x in all) {
        if (x.id == id) {
          c = x;
          break;
        }
      }
      if (c == null) continue;
      result[c.id] = cloneCard(c);
      if (c.parentId != null) queue.add(c.parentId!);
    }
    return result.values.toList();
  }

  @override
  Future<int> countDescendants(String workspaceId, String cardId) async {
    final all = _wsCards(workspaceId);
    var count = 0;
    final stack = <String>[cardId];
    final seen = <String>{};
    while (stack.isNotEmpty) {
      final cur = stack.removeLast();
      for (final c in all) {
        if (c.parentId == cur && seen.add(c.id)) {
          count++;
          stack.add(c.id);
        }
      }
    }
    return count;
  }

  @override
  Future<void> translateDescendants(
      String workspaceId, String cardId, double dx, double dy) async {
    final all = _wsCards(workspaceId);
    final ids = <String>{};
    final stack = <String>[cardId];
    while (stack.isNotEmpty) {
      final cur = stack.removeLast();
      for (final c in all) {
        if (c.parentId == cur && ids.add(c.id)) stack.add(c.id);
      }
    }
    for (final c in all) {
      if (ids.contains(c.id)) {
        c.x += dx;
        c.y += dy;
      }
    }
  }

  @override
  Future<void> saveCard(String workspaceId, CardModel card) async {
    final all = _wsCards(workspaceId);
    final i = all.indexWhere((c) => c.id == card.id);
    if (i >= 0) {
      all[i] = cloneCard(card);
    } else {
      all.add(cloneCard(card));
    }
  }

  @override
  Future<void> deleteCards(String workspaceId, Set<String> ids) async {
    _wsCards(workspaceId).removeWhere((c) => ids.contains(c.id));
    links[workspaceId]
        ?.removeWhere((l) => ids.contains(l.fromId) || ids.contains(l.toId));
  }

  @override
  Future<void> clearWorkspace(String workspaceId) async {
    _wsCards(workspaceId).clear();
    links[workspaceId]?.clear();
  }

  @override
  Future<List<LinkModel>> loadLinks(String workspaceId) async =>
      (links[workspaceId] ?? []).map(cloneLink).toList();

  @override
  Future<void> saveLink(String workspaceId, LinkModel link) async {
    final l = links.putIfAbsent(workspaceId, () => []);
    l.removeWhere((x) => x.id == link.id);
    l.add(cloneLink(link));
  }

  @override
  Future<void> deleteLink(String workspaceId, String linkId) async {
    links[workspaceId]?.removeWhere((l) => l.id == linkId);
  }

  @override
  Future<List<CardTypeModel>> loadCardTypes() async =>
      types.map(cloneType).toList();

  @override
  Future<void> saveCardType(CardTypeModel type) async {
    final i = types.indexWhere((t) => t.id == type.id);
    if (i >= 0) {
      types[i] = cloneType(type);
    } else {
      types.add(cloneType(type));
    }
  }

  @override
  Future<void> deleteCardType(String id) async =>
      types.removeWhere((t) => t.id == id);

  @override
  Future<Map<String, String>> loadSettings() async => Map.of(settings);
  @override
  Future<void> saveSetting(String key, String value) async =>
      settings[key] = value;

  static CardModel cloneCard(CardModel c) => CardModel(
        id: c.id,
        x: c.x,
        y: c.y,
        width: c.width,
        height: c.height,
        text: c.text,
        parentId: c.parentId,
        collapsed: c.collapsed,
        typeId: c.typeId,
        status: c.status,
      );

  static LinkModel cloneLink(LinkModel l) =>
      LinkModel(id: l.id, fromId: l.fromId, toId: l.toId);

  static CardTypeModel cloneType(CardTypeModel t) => CardTypeModel(
        id: t.id,
        name: t.name,
        iconRef: t.iconRef,
        accentColor: t.accentColor,
        bgColor: t.bgColor,
        textColor: t.textColor,
        tintable: t.tintable,
        sortOrder: t.sortOrder,
        isMain: t.isMain,
      );
}

Future<WorkspaceStore> makeStore(MemStorage mem) async {
  final settings = SettingsStore(mem);
  await settings.init();
  final store = WorkspaceStore(mem, settings);
  await store.init();
  return store;
}

CardModel makeCard(
  String id, {
  double x = 0,
  double y = 0,
  double w = 200,
  double h = 100,
  String text = '',
  String? parentId,
  bool collapsed = false,
  String? typeId,
}) =>
    CardModel(
      id: id,
      x: x,
      y: y,
      width: w,
      height: h,
      text: text,
      parentId: parentId,
      collapsed: collapsed,
      typeId: typeId,
    );