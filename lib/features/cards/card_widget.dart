import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../shared/theme.dart';
import 'card_model.dart';

class CardWidget extends StatefulWidget {
  final CardModel card;
  final bool selected;
  final bool highlighted;
  final bool editingEnabled;
  final int descendantCount;
  final VoidCallback? onTap;
  final ValueChanged<Offset> onMove;
  final Offset Function(Offset raw)? onSnap;
  final ValueChanged<Offset> onResizeUpdate;
  final ValueChanged<String> onTextChanged;
  final VoidCallback? onToggleCollapse;
  final VoidCallback? onGroupDrop;

  const CardWidget({
    super.key,
    required this.card,
    required this.selected,
    required this.onMove,
    required this.onResizeUpdate,
    required this.onTextChanged,
    this.onTap,
    this.highlighted = false,
    this.editingEnabled = true,
    this.descendantCount = 0,
    this.onSnap,
    this.onToggleCollapse,
    this.onGroupDrop,
  });

  @override
  State<CardWidget> createState() => _CardWidgetState();
}

class _CardWidgetState extends State<CardWidget> {
  Offset? _raw;

  void _panStart(DragStartDetails d) {
    _raw = Offset(widget.card.x, widget.card.y);
  }

  void _panUpdate(DragUpdateDetails d) {
    final raw = (_raw ?? Offset(widget.card.x, widget.card.y)) + d.delta;
    _raw = raw;
    final snapped = widget.onSnap?.call(raw) ?? raw;
    widget.onMove(snapped);
  }

  void _panEnd(DragEndDetails d) {
    _raw = null;
    if (HardwareKeyboard.instance.isControlPressed) {
      widget.onGroupDrop?.call();
    }
  }

  DateTime? _lastTap;

  void _handleTap(BuildContext context) {
    final now = DateTime.now();
    final isDouble =
        _lastTap != null && now.difference(_lastTap!).inMilliseconds < 300;
    _lastTap = isDouble ? null : now;
    if (isDouble && widget.editingEnabled) {
      _openEditor(context);
    } else {
      widget.onTap?.call();
    }
  }

  Future<void> _openEditor(BuildContext context) async {
    final colors = context.colors;
    final controller = TextEditingController(text: widget.card.text);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        title: Text(
          'Редактировать карточку',
          style: TextStyle(color: colors.text, fontSize: 16),
        ),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: controller,
            autofocus: true,
            maxLines: null,
            style: TextStyle(color: colors.text, fontSize: 14),
            cursorColor: colors.accent,
            decoration: InputDecoration(
              hintText: 'Текст...',
              hintStyle: TextStyle(color: colors.textDim),
              filled: true,
              fillColor: colors.bg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: colors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: colors.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: colors.accent),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Отмена', style: TextStyle(color: colors.textDim)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: Text('Сохранить', style: TextStyle(color: colors.accent)),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(milliseconds: 300), controller.dispose);
    if (result != null) widget.onTextChanged(result);
  }

  Widget _buildText(VibeColors colors) {
    final displayText =
        widget.card.text.isEmpty ? 'Двойной клик — редактировать' : widget.card.text;
    final style = TextStyle(
      color: widget.card.text.isEmpty ? colors.textDim : colors.text,
      fontSize: 14,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final tp = TextPainter(
          text: TextSpan(text: displayText, style: style),
          maxLines: null,
          textDirection: TextDirection.ltr,
        );
        tp.layout(maxWidth: constraints.maxWidth);
        final overflows = tp.height > constraints.maxHeight;

        if (overflows) {
          return Scrollbar(
            child: SingleChildScrollView(
              child: Text(displayText, style: style),
            ),
          );
        }
        return Text(displayText, style: style);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final borderColor = widget.selected
        ? colors.selection
        : widget.highlighted
            ? colors.accent
            : colors.cardBorder;

    return SizedBox(
      width: widget.card.width,
      height: widget.card.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => _handleTap(context),
              onPanStart: _panStart,
              onPanUpdate: _panUpdate,
              onPanEnd: _panEnd,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: borderColor,
                    width: (widget.selected || widget.highlighted) ? 2 : 1,
                  ),
                  boxShadow: [
                    if (widget.selected)
                      BoxShadow(
                        color: colors.selection.withValues(alpha: 0.35),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    const BoxShadow(
                      color: Colors.black26,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(12),
                child: _buildText(colors),
              ),
            ),
          ),
          if (widget.descendantCount > 0)
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: widget.onToggleCollapse,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: colors.canvasBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: colors.cardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.card.collapsed
                            ? Icons.chevron_right
                            : Icons.expand_more,
                        size: 14,
                        color: colors.textDim,
                      ),
                      Text(
                        '${widget.descendantCount}',
                        style: TextStyle(color: colors.textDim, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (widget.editingEnabled)
            Positioned(
              right: 0,
              bottom: 0,
              child: MouseRegion(
                cursor: SystemMouseCursors.resizeDownRight,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: (d) => widget.onResizeUpdate(d.delta),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CustomPaint(
                      painter: _ResizeHandlePainter(colors.textDim),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResizeHandlePainter extends CustomPainter {
  final Color color;
  const _ResizeHandlePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(size.width - 10, size.height - 3),
      Offset(size.width - 3, size.height - 3),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - 3, size.height - 10),
      Offset(size.width - 3, size.height - 3),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - 6, size.height - 6),
      Offset(size.width - 6, size.height - 3),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ResizeHandlePainter old) => old.color != color;
}
