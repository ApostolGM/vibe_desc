import 'card_status.dart';

class CardModel {
  String id;
  double x;
  double y;
  double width;
  double height;
  String text;
  String? parentId;
  bool collapsed;
  String? typeId;
  CardStatus? status;

  CardModel({
    required this.id,
    required this.x,
    required this.y,
    this.width = 200,
    this.height = 100,
    this.text = '',
    this.parentId,
    this.collapsed = false,
    this.typeId,
    this.status,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'text': text,
        'parentId': parentId,
        'collapsed': collapsed,
        'typeId': typeId,
        'status': status?.index,
      };

  factory CardModel.fromJson(Map<String, dynamic> j) => CardModel(
        id: j['id'] as String,
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        width: (j['width'] as num?)?.toDouble() ?? 200,
        height: (j['height'] as num?)?.toDouble() ?? 100,
        text: (j['text'] as String?) ?? '',
        parentId: j['parentId'] as String?,
        collapsed: (j['collapsed'] as bool?) ?? false,
        typeId: j['typeId'] as String?,
        status: j['status'] == null
            ? null
            : CardStatus.values[
                ((j['status'] as num).toInt()).clamp(0, 2)],
      );
}