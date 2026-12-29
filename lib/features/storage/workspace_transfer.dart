import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../cards/card_model.dart';
import '../cards/card_status.dart';
import '../cards/card_type_model.dart';
import '../links/link_model.dart';
import '../workspace/workspace_model.dart';

const String kTransferSchema = 'vibe-desc/1';

Map<String, dynamic> exportWorkspaceToMap(
  WorkspaceModel ws,
  List<CardModel> cards,
  List<LinkModel> links,
  List<CardTypeModel> types,
) {
  return {
    'schema': kTransferSchema,
    'exportedAt': DateTime.now().toIso8601String(),
    'workspace': {
      'id': ws.id,
      'name': ws.name,
      'camera': {
        'x': ws.cameraOffset.dx,
        'y': ws.cameraOffset.dy,
        'zoom': ws.cameraZoom,
      },
      'themeId': ws.themeId,
    },
    'cards': cards
        .map((c) => {
              'id': c.id,
              'x': c.x,
              'y': c.y,
              'width': c.width,
              'height': c.height,
              'text': c.text,
              'typeId': c.typeId,
              'status': c.status?.name,
              'parentId': c.parentId,
              'collapsed': c.collapsed,
            })
        .toList(),
    'links': links
        .map((l) => {
              'id': l.id,
              'fromId': l.fromId,
              'toId': l.toId,
            })
        .toList(),
    'types': types.map((t) => t.toJson()).toList(),
  };
}

class ImportedWorkspace {
  final String name;
  final Offset cameraOffset;
  final double cameraZoom;
  final String? themeId;
  final List<CardModel> cards;
  final List<LinkModel> links;
  final List<CardTypeModel> types;

  ImportedWorkspace({
    required this.name,
    required this.cameraOffset,
    required this.cameraZoom,
    required this.themeId,
    required this.cards,
    required this.links,
    required this.types,
  });
}

ImportedWorkspace parseWorkspaceImport(String jsonText) {
  final root = jsonDecode(jsonText) as Map<String, dynamic>;
  final schema = root['schema'] as String?;
  if (schema != null && schema != kTransferSchema) {
    throw FormatException('Неподдерживаемая схема: $schema');
  }
  final wsMap = root['workspace'] as Map<String, dynamic>? ?? {};
  final cam = wsMap['camera'] as Map<String, dynamic>?;

  final cards = <CardModel>[];
  for (final raw in (root['cards'] as List? ?? [])) {
    final j = raw as Map<String, dynamic>;
    final statusName = j['status'] as String?;
    CardStatus? status;
    if (statusName != null) {
      for (final s in CardStatus.values) {
        if (s.name == statusName) {
          status = s;
          break;
        }
      }
    }
    cards.add(CardModel(
      id: j['id'] as String,
      x: (j['x'] as num).toDouble(),
      y: (j['y'] as num).toDouble(),
      width: (j['width'] as num?)?.toDouble() ?? 200,
      height: (j['height'] as num?)?.toDouble() ?? 100,
      text: (j['text'] as String?) ?? '',
      typeId: j['typeId'] as String?,
      status: status,
      parentId: j['parentId'] as String?,
      collapsed: (j['collapsed'] as bool?) ?? false,
    ));
  }

  final links = <LinkModel>[];
  for (final raw in (root['links'] as List? ?? [])) {
    final j = raw as Map<String, dynamic>;
    links.add(LinkModel(
      id: j['id'] as String,
      fromId: j['fromId'] as String,
      toId: j['toId'] as String,
    ));
  }

  final types = <CardTypeModel>[];
  for (final raw in (root['types'] as List? ?? [])) {
    types.add(CardTypeModel.fromJson(raw as Map<String, dynamic>));
  }

  return ImportedWorkspace(
    name: (wsMap['name'] as String?)?.trim().isNotEmpty == true
        ? wsMap['name'] as String
        : 'Импортированное пространство',
    cameraOffset: cam == null
        ? Offset.zero
        : Offset(
            (cam['x'] as num?)?.toDouble() ?? 0,
            (cam['y'] as num?)?.toDouble() ?? 0,
          ),
    cameraZoom: (cam?['zoom'] as num?)?.toDouble() ?? 1.0,
    themeId: wsMap['themeId'] as String?,
    cards: cards,
    links: links,
    types: types,
  );
}