import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../cards/card_model.dart';
import 'link_model.dart';

class LinkSegment {
  final Offset a;
  final Offset b;
  const LinkSegment(this.a, this.b);
}

double _edgeDistance(double w, double h, Offset unit) {
  final hw = w / 2;
  final hh = h / 2;
  final tx = unit.dx.abs() > 1e-6 ? hw / unit.dx.abs() : double.infinity;
  final ty = unit.dy.abs() > 1e-6 ? hh / unit.dy.abs() : double.infinity;
  return math.min(tx, ty);
}

LinkSegment? computeLinkSegment(
  LinkModel link,
  List<CardModel> cards,
  Offset offset,
  double zoom,
) {
  CardModel? from;
  CardModel? to;
  for (final c in cards) {
    if (c.id == link.fromId) from = c;
    if (c.id == link.toId) to = c;
  }
  if (from == null || to == null) return null;

  final fromCenter =
      Offset(from.x + from.width / 2, from.y + from.height / 2) * zoom + offset;
  final toCenter =
      Offset(to.x + to.width / 2, to.y + to.height / 2) * zoom + offset;

  final dir = toCenter - fromCenter;
  final dist = dir.distance;
  if (dist < 1) return null;
  final unit = dir / dist;

  final fromEdge = fromCenter +
      unit * _edgeDistance(from.width * zoom, from.height * zoom, unit);
  final toEdge = toCenter -
      unit * _edgeDistance(to.width * zoom, to.height * zoom, unit);
  if ((toEdge - fromEdge).distance < 2) return null;

  return LinkSegment(fromEdge, toEdge);
}

class LinkPainter extends CustomPainter {
  final List<LinkModel> links;
  final List<CardModel> cards;
  final Offset offset;
  final double zoom;
  final int revision;
  final Color color;

  LinkPainter({
    required this.links,
    required this.cards,
    required this.offset,
    required this.zoom,
    required this.revision,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2 * zoom
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final link in links) {
      final seg = computeLinkSegment(link, cards, offset, zoom);
      if (seg == null) continue;

      canvas.drawLine(seg.a, seg.b, paint);

      final dir = seg.b - seg.a;
      final dist = dir.distance;
      if (dist < 1) continue;
      final unit = dir / dist;
      const headAngle = 0.45;
      final angle = math.atan2(unit.dy, unit.dx) + math.pi;
      final headLen = 12.0 * zoom;
      final p1 = seg.b +
          Offset(math.cos(angle - headAngle), math.sin(angle - headAngle)) *
              headLen;
      final p2 = seg.b +
          Offset(math.cos(angle + headAngle), math.sin(angle + headAngle)) *
              headLen;
      canvas.drawLine(seg.b, p1, paint);
      canvas.drawLine(seg.b, p2, paint);
    }
  }

  @override
  bool shouldRepaint(LinkPainter old) =>
      old.revision != revision ||
      old.offset != offset ||
      old.zoom != zoom ||
      old.color != color;
}
