import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../shared/theme.dart';
import '../settings/settings_store.dart';
import 'card_icon.dart';
import 'card_model.dart';
import 'card_status.dart';
import 'card_type_model.dart';

class CardWidget extends StatefulWidget {
  final CardModel card;
  final CardTypeModel? cardType;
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
  final void Function(Offset globalPos, bool shift)? onContextMenu;

  const CardWidget({
    super.key,
    required this.card,
    required this.selected,
    required this.onMove,
    required this.onResizeUpdate,
    required this.onTextChanged,
    this.cardType,
    this.onTap,
    this.highlighted = false,
    this.editingEnabled = true,
    this.descendantCount = 0,
    this.onSnap,
    this.onToggleCollapse,
    this.onGroupDrop,
    this.onContextMenu,
  });

  @override
  State<CardWidget> createState() => _CardWidgetState();
}

class _CardWidgetState extends State<CardWidget> {
  Offset? _raw;
  bool _appeared = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _appeared = true);
    });
  }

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
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.enter): () =>
                  Navigator.of(ctx).pop(controller.text),
            },
            child: TextField(
              controller: controller,
              autofocus: true,
              maxLines: null,
              style: TextStyle(color: colors.text, fontSize: 14),
              cursorColor: colors.accent,
              decoration: InputDecoration(
                hintText: 'Текст... (Enter — сохранить, Shift+Enter — перенос)',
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

  Widget _buildText(Color color, Color dimColor) {
    final displayText =
        widget.card.text.isEmpty ? 'Двойной клик — редактировать' : widget.card.text;
    final style = TextStyle(
      color: widget.card.text.isEmpty ? dimColor : color,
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
    final settings = context.watch<SettingsStore>();
    final animations = settings.animationsEnabled;
    final type = widget.cardType;
    final accent = type != null ? Color(type.accentColor) : colors.accent;
    final bg = type != null ? Color(type.bgColor) : colors.card;
    final fg = type != null ? Color(type.textColor) : colors.text;
    final iconRef = type?.iconRef ?? 'mat:description';
    final tintable = type?.tintable ?? true;

    final borderColor = widget.selected
        ? colors.selection
        : widget.highlighted
            ? colors.accent
            : colors.cardBorder;
    final canDrag = widget.editingEnabled;

    final inner = SizedBox(
      width: widget.card.width,
      height: widget.card.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => _handleTap(context),
              onPanStart: canDrag ? _panStart : null,
              onPanUpdate: canDrag ? _panUpdate : null,
              onPanEnd: canDrag ? _panEnd : null,
              onSecondaryTapDown: (d) => widget.onContextMenu?.call(
                d.globalPosition,
                HardwareKeyboard.instance.isShiftPressed,
              ),
              child: AnimatedContainer(
                duration: animations
                    ? const Duration(milliseconds: 250)
                    : Duration.zero,
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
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
                padding: const EdgeInsets.all(10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _IconBox(
                      iconRef: iconRef,
                      tintable: tintable,
                      accent: accent,
                      status: widget.card.status,
                      bg: bg,
                      size: 40,
                      animations: animations,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _buildText(fg, colors.textDim)),
                  ],
                ),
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

    if (!animations) return inner;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: _appeared ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.scale(
          scale: 0.96 + 0.04 * t,
          alignment: Alignment.center,
          child: child,
        ),
      ),
      child: inner,
    );
  }
}

class _IconBox extends StatelessWidget {
  final String iconRef;
  final bool tintable;
  final Color accent;
  final Color bg;
  final CardStatus? status;
  final double size;
  final bool animations;

  const _IconBox({
    required this.iconRef,
    required this.tintable,
    required this.accent,
    required this.bg,
    required this.status,
    required this.size,
    required this.animations,
  });

  Color _statusColor(CardStatus s) {
    switch (s) {
      case CardStatus.planned:
        return const Color(0xFF42A5F5);
      case CardStatus.inProgress:
        return const Color(0xFFFFA726);
      case CardStatus.done:
        return const Color(0xFF66BB6A);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dot = status == null
        ? const SizedBox.shrink()
        : AnimatedScale(
            scale: 1.0,
            duration: animations
                ? const Duration(milliseconds: 250)
                : Duration.zero,
            curve: Curves.elasticOut,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: _statusColor(status!),
                shape: BoxShape.circle,
                border: Border.all(color: bg, width: 1.5),
              ),
            ),
          );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: animations
                ? const Duration(milliseconds: 250)
                : Duration.zero,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(size * 0.22),
            ),
            child: Center(
              child: CardIcon(
                iconRef: iconRef,
                size: size * 0.55,
                color: Colors.white,
                tintable: tintable,
              ),
            ),
          ),
          if (status != null)
            Positioned(
              top: 3,
              right: 3,
              child: AnimatedSwitcher(
                duration: animations
                    ? const Duration(milliseconds: 250)
                    : Duration.zero,
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: anim,
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: KeyedSubtree(
                  key: ValueKey('status_${status!.name}'),
                  child: dot,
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