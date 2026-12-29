import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../shared/theme.dart';
import '../cards/card_model.dart';
import '../links/link_model.dart';
import '../storage/storage.dart';
import '../workspace/workspace_store.dart';

class MinimapWidget extends StatefulWidget {
  const MinimapWidget({super.key});

  static const double w = 200;
  static const double h = 140;

  @override
  State<MinimapWidget> createState() => _MinimapWidgetState();
}

class _MinimapWidgetState extends State<MinimapWidget> {
  List<CardModel> _allCards = [];
  List<LinkModel> _allLinks = [];
  int _loadedDataRevision = -1;
  String? _loadedWs;
  Timer? _reloadTimer;

  void _scheduleLoad(WorkspaceStore store) {
    final ws = store.activeWorkspace;
    if (ws == null) return;
    if (_loadedWs == ws.id && _loadedDataRevision == store.dataRevision) {
      return;
    }
    _reloadTimer?.cancel();
    _reloadTimer = Timer(const Duration(milliseconds: 250), () async {
      if (!mounted) return;
      _loadedWs = ws.id;
      _loadedDataRevision = store.dataRevision;
      final storage = context.read<Storage>();
      final cards = await storage.loadAllCards(ws.id);
      final links = await storage.loadLinks(ws.id);
      if (!mounted) return;
      setState(() {
        _allCards = cards;
        _allLinks = links;
      });
    });
  }

  @override
  void dispose() {
    _reloadTimer?.cancel();
    super.dispose();
  }

  List<CardModel> _mergeCards(WorkspaceStore store) {
    final memory = {for (final c in store.visibleCards) c.id: c};
    final merged = <CardModel>[];
    for (final c in _allCards) {
      merged.add(memory.remove(c.id) ?? c);
    }
    merged.addAll(memory.values);
    return merged;
  }

  List<LinkModel> _mergeLinks(WorkspaceStore store) {
    final memory = {for (final l in store.visibleLinks) l.id: l};
    final merged = <LinkModel>[];
    for (final l in _allLinks) {
      merged.add(memory.remove(l.id) ?? l);
    }
    merged.addAll(memory.values);
    return merged;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<WorkspaceStore>();
    final colors = context.colors;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scheduleLoad(store);
    });

    final hidden = store.hiddenCardIds;
    final cards =
        _mergeCards(store).where((c) => !hidden.contains(c.id)).toList();
    final links = _mergeLinks(store)
        .where((l) =>
            !hidden.contains(l.fromId) && !hidden.contains(l.toId))
        .toList();

    final viewport = store.viewportSize == Size.zero
        ? const Size(1200, 800)
        : store.viewportSize;
    final zoom = store.cameraZoom;
    final offset = store.cameraOffset;

    Rect? bbox;
    for (final c in cards) {
      final r = Rect.fromLTWH(c.x, c.y, c.width, c.height);
      bbox = bbox == null ? r : bbox.expandToInclude(r);
    }
    final viewWorld = Rect.fromLTWH(
      -offset.dx / zoom,
      -offset.dy / zoom,
      viewport.width / zoom,
      viewport.height / zoom,
    );
    bbox = bbox == null ? viewWorld : bbox.expandToInclude(viewWorld);
    final box = bbox.inflate(bbox.longestSide * 0.08 + 60);

    final scale =
        (MinimapWidget.w / box.width) < (MinimapWidget.h / box.height)
            ? MinimapWidget.w / box.width
            : MinimapWidget.h / box.height;

    Offset toMini(Offset p) =>
        Offset((p.dx - box.left) * scale, (p.dy - box.top) * scale);
    Offset toWorld(Offset p) =>
        Offset(p.dx / scale + box.left, p.dy / scale + box.top);

    return Container(
      width: MinimapWidget.w,
      height: MinimapWidget.h,
      decoration: BoxDecoration(
        color: colors.bg.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.cardBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => store.centerCameraOn(toWorld(d.localPosition)),
          onPanStart: (d) => store.centerCameraOn(toWorld(d.localPosition)),
          onPanUpdate: (d) {
            final worldDelta = d.delta / scale;
            store.panCamera(-worldDelta * zoom);
          },
          child: CustomPaint(
            painter: _MinimapPainter(
              cards: cards,
              links: links,
              viewWorld: viewWorld,
              toMini: toMini,
              scale: scale,
              colors: colors,
            ),
          ),
        ),
      ),
    );
  }
}

class _MinimapPainter extends CustomPainter {
  final List<CardModel> cards;
  final List<LinkModel> links;
  final Rect viewWorld;
  final Offset Function(Offset) toMini;
  final double scale;
  final VibeColors colors;

  _MinimapPainter({
    required this.cards,
    required this.links,
    required this.viewWorld,
    required this.toMini,
    required this.scale,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final linkPaint = Paint()
      ..color = colors.link.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (final l in links) {
      CardModel? from;
      CardModel? to;
      for (final c in cards) {
        if (c.id == l.fromId) from = c;
        if (c.id == l.toId) to = c;
      }
      if (from == null || to == null) continue;
      canvas.drawLine(
        toMini(Offset(from.x + from.width / 2, from.y + from.height / 2)),
        toMini(Offset(to.x + to.width / 2, to.y + to.height / 2)),
        linkPaint,
      );
    }

    final cardFill = Paint()..color = colors.card;
    final cardStroke = Paint()
      ..color = colors.cardBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final c in cards) {
      final p = toMini(Offset(c.x, c.y));
      final r = Rect.fromLTWH(p.dx, p.dy, c.width * scale, c.height * scale);
      canvas.drawRect(r, cardFill);
      canvas.drawRect(r, cardStroke);
    }

    final vpTopLeft = toMini(viewWorld.topLeft);
    final vpRect = Rect.fromLTWH(
      vpTopLeft.dx,
      vpTopLeft.dy,
      viewWorld.width * scale,
      viewWorld.height * scale,
    );
    canvas.drawRect(
      vpRect,
      Paint()
        ..color = colors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _MinimapPainter oldDelegate) => true;
}