import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../shared/theme.dart';
import '../cards/card_context_menu.dart';
import '../cards/card_type_picker_dialog.dart';
import '../cards/card_widget.dart';
import '../links/link_painter.dart';
import '../minimap/minimap_widget.dart';
import '../workspace/workspace_store.dart';

class CanvasWidget extends StatefulWidget {
  const CanvasWidget({super.key});

  @override
  State<CanvasWidget> createState() => _CanvasWidgetState();
}

class _CanvasWidgetState extends State<CanvasWidget> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.of(context).size;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<WorkspaceStore>().setViewportSize(size);
      }
    });
  }

  double _distanceToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 == 0) return (p - a).distance;
    var t = ((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2;
    t = t.clamp(0.0, 1.0);
    final proj = a + ab * t;
    return (p - proj).distance;
  }

  void _showLinkMenu(BuildContext context, Offset pos, String linkId) {
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(pos.dx, pos.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: const [
        PopupMenuItem(value: 'del', child: Text('Удалить связь')),
      ],
    ).then((v) {
      if (v == 'del' && context.mounted) {
        context.read<WorkspaceStore>().deleteLink(linkId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<WorkspaceStore>();
    final colors = context.colors;
    final cards = store.visibleCards;
    final links = store.visibleLinks;
    final offset = store.cameraOffset;
    final zoom = store.cameraZoom;

    final wsThemeId = store.activeWorkspace?.themeId;
    final effectiveTheme =
        store.settings.themeById(wsThemeId ?? store.settings.themeId);

    return Stack(
      children: [
        Positioned.fill(
          child: Listener(
            onPointerSignal: (event) {
              if (event is PointerScrollEvent) {
                GestureBinding.instance.pointerSignalResolver.register(
                  event,
                  (e) {
                    final factor = event.scrollDelta.dy > 0 ? 0.9 : 1.1;
                    store.zoomCameraAt(event.localPosition, factor);
                  },
                );
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (d) => store.panCamera(d.delta),
              onPanEnd: (_) => store.reloadVisibleCardsNow(),
              onTap: () {
                if (store.linkMode && store.linkSourceId != null) {
                  store.cancelLinkSource();
                } else if (!store.linkMode) {
                  store.clearSelection();
                }
              },
              onSecondaryTapDown: (details) {
                final pos = details.localPosition;
                for (final l in links) {
                  final seg = computeLinkSegment(l, cards, offset, zoom);
                  if (seg == null) continue;
                  if (_distanceToSegment(pos, seg.a, seg.b) < 8) {
                    _showLinkMenu(context, pos, l.id);
                    break;
                  }
                }
              },
              child: ClipRect(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _GridPainter(
                          offset,
                          zoom,
                          colors,
                          effectiveTheme.gridStyle,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: LinkPainter(
                          links: links,
                          cards: cards,
                          offset: offset,
                          zoom: zoom,
                          revision: store.revision,
                          color: colors.link,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: cards.map((c) {
                          final screenX = c.x * zoom + offset.dx;
                          final screenY = c.y * zoom + offset.dy;
                          return Positioned(
                            key: ValueKey(c.id),
                            left: screenX,
                            top: screenY,
                            child: Transform.scale(
                              scale: zoom,
                              alignment: Alignment.topLeft,
                              child: CardWidget(
                                card: c,
                                cardType: store.typeFor(c.typeId),
                                selected: store.isSelected(c.id),
                                descendantCount: store.descendantCount(c.id),
                                onTap: () {
                                  if (store.linkMode) {
                                    store.handleCardTap(c.id);
                                  } else if (HardwareKeyboard
                                          .instance.isShiftPressed ||
                                      HardwareKeyboard
                                          .instance.isControlPressed) {
                                    store.toggleSelect(c.id);
                                  } else {
                                    store.selectOnly(c.id);
                                  }
                                },
                                onMove: (pos) => store.moveCardTo(c.id, pos),
                                onSnap: (raw) => store.snapPosition(c.id, raw),
                                onResizeUpdate: (delta) => store.resizeCard(
                                  c.id,
                                  c.width + delta.dx,
                                  c.height + delta.dy,
                                ),
                                onTextChanged: (text) =>
                                    store.updateCardText(c.id, text),
                                onToggleCollapse: () =>
                                    store.toggleCollapse(c.id),
                                onGroupDrop: () => store.tryGroupDrop(c.id),
                                onContextMenu: (pos, shift) {
                                  if (shift) {
                                    showCardTypePicker(context, c, store);
                                  } else {
                                    showCardContextMenu(context, pos, c, store);
                                  }
                                },
                                highlighted: store.linkMode &&
                                    store.linkSourceId == c.id,
                                editingEnabled: !store.linkMode,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (store.linkMode)
                      Positioned(
                        top: 16,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: colors.card,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: colors.accent),
                            ),
                            child: Text(
                              'Линк-мод: кликните по двум карточкам',
                              style: TextStyle(
                                  color: colors.text, fontSize: 12),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const Positioned(right: 16, bottom: 16, child: MinimapWidget()),
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  final Offset offset;
  final double zoom;
  final VibeColors colors;
  final GridStyle style;

  _GridPainter(this.offset, this.zoom, this.colors, this.style);

  double _start(double o, double step) {
    double s = o % step;
    if (s > 0) s -= step;
    return s;
  }

  void _dots(Canvas canvas, Size size, double step, Paint paint, double radius) {
    if (step < 8) return;
    final sx = _start(offset.dx, step);
    final sy = _start(offset.dy, step);
    for (double x = sx; x < size.width; x += step) {
      for (double y = sy; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  void _lines(Canvas canvas, Size size, double minorStep, Paint minor,
      double majorStep, Paint major) {
    if (minorStep >= 8) {
      for (double x = _start(offset.dx, minorStep);
          x < size.width;
          x += minorStep) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), minor);
      }
      for (double y = _start(offset.dy, minorStep);
          y < size.height;
          y += minorStep) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), minor);
      }
    }
    for (double x = _start(offset.dx, majorStep);
        x < size.width;
        x += majorStep) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), major);
    }
    for (double y = _start(offset.dy, majorStep);
        y < size.height;
        y += majorStep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), major);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.canvasBg);
    final step = 50 * zoom;
    switch (style) {
      case GridStyle.dot:
        _dots(canvas, size, step, Paint()..color = colors.grid, 1.6 * zoom);
        break;
      case GridStyle.softDot:
        _dots(
          canvas,
          size,
          step,
          Paint()..color = colors.grid.withValues(alpha: 0.85),
          1.3 * zoom,
        );
        break;
      case GridStyle.technical:
        _lines(
          canvas,
          size,
          step,
          Paint()
            ..color = colors.grid
            ..strokeWidth = 1,
          step * 5,
          Paint()
            ..color = colors.grid
            ..strokeWidth = 1.6,
        );
        break;
      case GridStyle.graph:
        _lines(
          canvas,
          size,
          step * 0.5,
          Paint()
            ..color = colors.grid.withValues(alpha: 0.7)
            ..strokeWidth = 1,
          step,
          Paint()
            ..color = colors.grid
            ..strokeWidth = 1.4,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.offset != offset ||
      old.zoom != zoom ||
      old.colors != colors ||
      old.style != style;
}