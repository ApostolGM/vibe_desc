import 'dart:ui';
import '../cards/card_model.dart';
import '../cards/card_type_model.dart';
import '../links/link_model.dart';
import '../workspace/workspace_model.dart';

abstract class Storage {
  Future<void> init();
  Future<void> close();

  Future<List<WorkspaceModel>> loadWorkspaces();
  Future<void> saveWorkspace(WorkspaceModel ws);
  Future<void> deleteWorkspace(String id);
  Future<String?> getActiveWorkspaceId();
  Future<void> setActiveWorkspaceId(String id);

  Future<List<CardModel>> loadCards(String workspaceId,
      {Rect? worldRect, int? limit});
  Future<List<CardModel>> loadCardAncestors(
      String workspaceId, Iterable<String> ids);
  Future<int> countDescendants(String workspaceId, String cardId);
  Future<void> translateDescendants(
      String workspaceId, String cardId, double dx, double dy);
  Future<void> saveCard(String workspaceId, CardModel card);
  Future<void> deleteCards(String workspaceId, Set<String> ids);
  Future<List<CardModel>> loadAllCards(String workspaceId);
  Future<void> clearWorkspace(String workspaceId);

  Future<List<LinkModel>> loadLinks(String workspaceId);
  Future<void> saveLink(String workspaceId, LinkModel link);
  Future<void> deleteLink(String workspaceId, String linkId);

  Future<List<CardTypeModel>> loadCardTypes();
  Future<void> saveCardType(CardTypeModel type);
  Future<void> deleteCardType(String id);

  Future<Map<String, String>> loadSettings();
  Future<void> saveSetting(String key, String value);
}