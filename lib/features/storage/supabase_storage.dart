import 'dart:ui';
import '../cards/card_model.dart';
import '../cards/card_type_model.dart';
import '../links/link_model.dart';
import '../workspace/workspace_model.dart';
import 'storage.dart';

class SupabaseStorage implements Storage {
  @override
  Future<void> init() async {}
  @override
  Future<void> close() async {}

  @override
  Future<List<WorkspaceModel>> loadWorkspaces() async => [];
  @override
  Future<void> saveWorkspace(WorkspaceModel ws) async {}
  @override
  Future<void> deleteWorkspace(String id) async {}
  @override
  Future<String?> getActiveWorkspaceId() async => null;
  @override
  Future<void> setActiveWorkspaceId(String id) async {}

  @override
  Future<List<CardModel>> loadCards(String workspaceId,
          {Rect? worldRect, int? limit}) async =>
      [];
  @override
  Future<List<CardModel>> loadCardAncestors(
          String workspaceId, Iterable<String> ids) async =>
      [];
  @override
  Future<int> countDescendants(String workspaceId, String cardId) async => 0;
  @override
  Future<void> translateDescendants(
      String workspaceId, String cardId, double dx, double dy) async {}
  @override
  Future<void> saveCard(String workspaceId, CardModel card) async {}
  @override
  Future<void> deleteCards(String workspaceId, Set<String> ids) async {}
  @override
  Future<List<CardModel>> loadAllCards(String workspaceId) async => [];
  @override
  Future<void> clearWorkspace(String workspaceId) async {}

  @override
  Future<List<LinkModel>> loadLinks(String workspaceId) async => [];
  @override
  Future<void> saveLink(String workspaceId, LinkModel link) async {}
  @override
  Future<void> deleteLink(String workspaceId, String linkId) async {}

  @override
  Future<List<CardTypeModel>> loadCardTypes() async => [];
  @override
  Future<void> saveCardType(CardTypeModel type) async {}
  @override
  Future<void> deleteCardType(String id) async {}

  @override
  Future<Map<String, String>> loadSettings() async => {};
  @override
  Future<void> saveSetting(String key, String value) async {}
}