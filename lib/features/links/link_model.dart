class LinkModel {
  String id;
  String fromId;
  String toId;

  LinkModel({required this.id, required this.fromId, required this.toId});

  Map<String, dynamic> toJson() => {'id': id, 'fromId': fromId, 'toId': toId};

  factory LinkModel.fromJson(Map<String, dynamic> j) => LinkModel(
    id: j['id'] as String,
    fromId: j['fromId'] as String,
    toId: j['toId'] as String,
  );
}

