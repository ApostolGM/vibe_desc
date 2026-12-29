import 'dart:ui';

import '../cards/card_model.dart';
import '../links/link_model.dart';

class WorkspaceModel {
  String id;
  String name;
  List<CardModel> cards;
  List<LinkModel> links;
  Offset cameraOffset;
  double cameraZoom;
  String? themeId;

  WorkspaceModel({
    required this.id,
    required this.name,
    List<CardModel>? cards,
    List<LinkModel>? links,
    Offset? cameraOffset,
    this.cameraZoom = 1.0,
    this.themeId,
  }) : cards = cards ?? [],
       links = links ?? [],
       cameraOffset = cameraOffset ?? Offset.zero;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'cards': cards.map((c) => c.toJson()).toList(),
        'links': links.map((l) => l.toJson()).toList(),
        'camera': {
          'x': cameraOffset.dx,
          'y': cameraOffset.dy,
          'zoom': cameraZoom,
        },
        'themeId': themeId,
      };

  factory WorkspaceModel.fromJson(Map<String, dynamic> j) {
    final cam = j['camera'] as Map<String, dynamic>?;
    return WorkspaceModel(
      id: j['id'] as String,
      name: j['name'] as String,
      cards: (j['cards'] as List?)
          ?.map((c) => CardModel.fromJson(c as Map<String, dynamic>))
          .toList(),
      links: (j['links'] as List?)
          ?.map((l) => LinkModel.fromJson(l as Map<String, dynamic>))
          .toList(),
      cameraOffset: cam == null
          ? null
          : Offset(
              (cam['x'] as num?)?.toDouble() ?? 0,
              (cam['y'] as num?)?.toDouble() ?? 0,
            ),
      cameraZoom: (cam?['zoom'] as num?)?.toDouble() ?? 1.0,
      themeId: j['themeId'] as String?,
    );
  }
}