class CardTypeModel {
  String id;
  String name;
  String iconRef;
  int accentColor;
  int bgColor;
  int textColor;
  bool tintable;
  int sortOrder;
  bool isMain;

  CardTypeModel({
    required this.id,
    required this.name,
    this.iconRef = 'mat:description',
    this.accentColor = 0xFF6FA89A,
    this.bgColor = 0xFF232833,
    this.textColor = 0xFFE8EBF2,
    this.tintable = true,
    this.sortOrder = 0,
    this.isMain = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconRef': iconRef,
        'accentColor': accentColor,
        'bgColor': bgColor,
        'textColor': textColor,
        'tintable': tintable,
        'sortOrder': sortOrder,
        'isMain': isMain,
      };

  factory CardTypeModel.fromJson(Map<String, dynamic> j) => CardTypeModel(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        iconRef: j['iconRef'] as String? ?? 'mat:description',
        accentColor: (j['accentColor'] as num?)?.toInt() ?? 0xFF6FA89A,
        bgColor: (j['bgColor'] as num?)?.toInt() ?? 0xFF232833,
        textColor: (j['textColor'] as num?)?.toInt() ?? 0xFFE8EBF2,
        tintable: (j['tintable'] as bool?) ?? true,
        sortOrder: (j['sortOrder'] as num?)?.toInt() ?? 0,
        isMain: (j['isMain'] as bool?) ?? false,
      );
}