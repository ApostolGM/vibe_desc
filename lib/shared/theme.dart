import 'package:material_ui/material_ui.dart';

enum GridStyle { dot, softDot, technical, graph }

@immutable
class VibeColors extends ThemeExtension<VibeColors> {
  final Color bg;
  final Color canvasBg;
  final Color card;
  final Color cardBorder;
  final Color accent;
  final Color text;
  final Color textDim;
  final Color grid;
  final Color selection;
  final Color link;

  const VibeColors({
    required this.bg,
    required this.canvasBg,
    required this.card,
    required this.cardBorder,
    required this.accent,
    required this.text,
    required this.textDim,
    required this.grid,
    required this.selection,
    required this.link,
  });

  Map<String, dynamic> toJson() => {
        'bg': bg.toARGB32(),
        'canvasBg': canvasBg.toARGB32(),
        'card': card.toARGB32(),
        'cardBorder': cardBorder.toARGB32(),
        'accent': accent.toARGB32(),
        'text': text.toARGB32(),
        'textDim': textDim.toARGB32(),
        'grid': grid.toARGB32(),
        'selection': selection.toARGB32(),
        'link': link.toARGB32(),
      };

  factory VibeColors.fromJson(Map<String, dynamic> j) => VibeColors(
        bg: Color(j['bg'] as int),
        canvasBg: Color(j['canvasBg'] as int),
        card: Color(j['card'] as int),
        cardBorder: Color(j['cardBorder'] as int),
        accent: Color(j['accent'] as int),
        text: Color(j['text'] as int),
        textDim: Color(j['textDim'] as int),
        grid: Color(j['grid'] as int),
        selection: Color(j['selection'] as int),
        link: Color(j['link'] as int),
      );

  @override
  VibeColors copyWith({
    Color? bg,
    Color? canvasBg,
    Color? card,
    Color? cardBorder,
    Color? accent,
    Color? text,
    Color? textDim,
    Color? grid,
    Color? selection,
    Color? link,
  }) =>
      VibeColors(
        bg: bg ?? this.bg,
        canvasBg: canvasBg ?? this.canvasBg,
        card: card ?? this.card,
        cardBorder: cardBorder ?? this.cardBorder,
        accent: accent ?? this.accent,
        text: text ?? this.text,
        textDim: textDim ?? this.textDim,
        grid: grid ?? this.grid,
        selection: selection ?? this.selection,
        link: link ?? this.link,
      );

  @override
  VibeColors lerp(ThemeExtension<VibeColors>? other, double t) {
    if (other is! VibeColors) return this;
    return VibeColors(
      bg: Color.lerp(bg, other.bg, t)!,
      canvasBg: Color.lerp(canvasBg, other.canvasBg, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      text: Color.lerp(text, other.text, t)!,
      textDim: Color.lerp(textDim, other.textDim, t)!,
      grid: Color.lerp(grid, other.grid, t)!,
      selection: Color.lerp(selection, other.selection, t)!,
      link: Color.lerp(link, other.link, t)!,
    );
  }
}

class VibeTheme {
  final String id;
  final String name;
  final Brightness brightness;
  final VibeColors colors;
  final GridStyle gridStyle;
  final bool isCustom;

  const VibeTheme({
    required this.id,
    required this.name,
    required this.brightness,
    required this.colors,
    required this.gridStyle,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'brightness': brightness.name,
        'gridStyle': gridStyle.name,
        'colors': colors.toJson(),
        'isCustom': isCustom,
      };

  factory VibeTheme.fromJson(Map<String, dynamic> j) => VibeTheme(
        id: j['id'] as String,
        name: j['name'] as String,
        brightness: j['brightness'] == 'light' ? Brightness.light : Brightness.dark,
        gridStyle: GridStyle.values.firstWhere(
          (g) => g.name == j['gridStyle'],
          orElse: () => GridStyle.dot,
        ),
        colors: VibeColors.fromJson(j['colors'] as Map<String, dynamic>),
        isCustom: (j['isCustom'] as bool?) ?? true,
      );

  static const black = VibeTheme(
    id: 'black',
    name: 'Тёмная',
    brightness: Brightness.dark,
    gridStyle: GridStyle.technical,
    colors: VibeColors(
      bg: Color(0xFF000000),
      canvasBg: Color(0xFF000000),
      card: Color(0xFF0E0F12),
      cardBorder: Color(0xFF222530),
      accent: Color(0xFFA78BFA),
      text: Color(0xFFE8EAF0),
      textDim: Color(0xFF6F7482),
      grid: Color(0xFF1C1F2A),
      selection: Color(0xFFC4B5FD),
      link: Color(0xFFB39DDB),
    ),
  );

  static const light = VibeTheme(
    id: 'light',
    name: 'Светлая',
    brightness: Brightness.light,
    gridStyle: GridStyle.softDot,
    colors: VibeColors(
      bg: Color(0xFFE3E1DA),
      canvasBg: Color(0xFFECEAE3),
      card: Color(0xFFFFFFFF),
      cardBorder: Color(0xFFC9C5BB),
      accent: Color(0xFF5F8F84),
      text: Color(0xFF1A1D23),
      textDim: Color(0xFF6E7685),
      grid: Color(0xFFBDB8AD),
      selection: Color(0xFF3E4C63),
      link: Color(0xFF6F86C9),
    ),
  );

  static const original = VibeTheme(
    id: 'original',
    name: 'Оригинальная',
    brightness: Brightness.dark,
    gridStyle: GridStyle.dot,
    colors: VibeColors(
      bg: Color(0xFF12141A),
      canvasBg: Color(0xFF161922),
      card: Color(0xFF232833),
      cardBorder: Color(0xFF343B4A),
      accent: Color(0xFF6FA89A),
      text: Color(0xFFE8EBF2),
      textDim: Color(0xFF8D96A8),
      grid: Color(0xFF3A4254),
      selection: Color(0xFFF0F2F5),
      link: Color(0xFF8C9EFF),
    ),
  );

  static const book = VibeTheme(
    id: 'book',
    name: 'Книжная',
    brightness: Brightness.light,
    gridStyle: GridStyle.graph,
    colors: VibeColors(
      bg: Color(0xFFDFD0B8),
      canvasBg: Color(0xFFEADCC4),
      card: Color(0xFFFBF4E4),
      cardBorder: Color(0xFFCBB694),
      accent: Color(0xFFB5653A),
      text: Color(0xFF2A2118),
      textDim: Color(0xFF7A6650),
      grid: Color(0xFFC9B692),
      selection: Color(0xFF7E9A6E),
      link: Color(0xFFA9714B),
    ),
  );

  static const List<VibeTheme> all = [original, black, light, book];

  static VibeTheme byId(String id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return original;
  }
}

ThemeData buildThemeData(VibeTheme t) {
  final c = t.colors;
  final base = ThemeData(
    brightness: t.brightness,
    useMaterial3: true,
    scaffoldBackgroundColor: c.bg,
  );
  return base.copyWith(
    extensions: [c],
    colorScheme: base.colorScheme.copyWith(
      primary: c.accent,
      onPrimary: t.brightness == Brightness.dark ? Colors.black : Colors.white,
      secondary: c.accent,
      onSecondary:
          t.brightness == Brightness.dark ? Colors.black : Colors.white,
      tertiary: c.accent,
      onTertiary:
          t.brightness == Brightness.dark ? Colors.black : Colors.white,
      surface: c.card,
      onSurface: c.text,
    ),
    textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return c.accent;
        return c.textDim;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return c.accent.withValues(alpha: 0.45);
        }
        return c.cardBorder;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return c.accent;
        return c.cardBorder;
      }),
    ),
  );
}

extension VibeColorsContext on BuildContext {
  VibeColors get colors => Theme.of(this).extension<VibeColors>()!;
}