import 'package:material_ui/material_ui.dart';
import '../../shared/theme.dart';
import '../workspace/parent_picker_dialog.dart';
import '../workspace/workspace_store.dart';
import 'card_model.dart';
import 'card_status.dart';

Future<void> showCardContextMenu(
  BuildContext context,
  Offset globalPos,
  CardModel card,
  WorkspaceStore store,
) async {
  final colors = context.colors;
  final overlay =
      Overlay.of(context).context.findRenderObject() as RenderBox;
  final types = store.cardTypes;

  final items = <PopupMenuEntry<String>>[];
  items.add(_header('Статус', colors));
  items.add(_statusItem(card.status, CardStatus.planned,
      'Запланировано', const Color(0xFF42A5F5), colors));
  items.add(_statusItem(card.status, CardStatus.inProgress,
      'В работе', const Color(0xFFFFA726), colors));
  items.add(_statusItem(card.status, CardStatus.done,
      'Готово', const Color(0xFF66BB6A), colors));
  items.add(_statusItem(card.status, null, 'Без статуса', null, colors));
  items.add(const PopupMenuDivider());

  items.add(_header('Тип карточки', colors));
  items.add(_typeItem(card.typeId, null, 'Без типа', colors));
  for (final t in types) {
    items.add(_typeItem(card.typeId, t.id, t.name, colors, accent: Color(t.accentColor)));
  }
  items.add(const PopupMenuDivider());

  items.add(PopupMenuItem<String>(
    value: 'parent',
    child: Row(
      children: [
        Icon(Icons.folder_outlined, size: 16, color: colors.text),
        const SizedBox(width: 8),
        Text('Выбрать родителя…', style: TextStyle(color: colors.text)),
      ],
    ),
  ));
  items.add(PopupMenuItem<String>(
    value: 'delete',
    child: Row(
      children: [
        Icon(Icons.delete_outline, size: 16, color: colors.text),
        const SizedBox(width: 8),
        Text('Удалить', style: TextStyle(color: colors.text)),
      ],
    ),
  ));

  final result = await showMenu<String>(
    context: context,
    position: RelativeRect.fromLTRB(
      globalPos.dx,
      globalPos.dy,
      overlay.size.width - globalPos.dx,
      overlay.size.height - globalPos.dy,
    ),
    color: colors.card,
    items: items,
  );
  if (result == null || !context.mounted) return;

  if (result == 'status:planned') {
    store.setCardStatus(card.id, CardStatus.planned);
  } else if (result == 'status:inProgress') {
    store.setCardStatus(card.id, CardStatus.inProgress);
  } else if (result == 'status:done') {
    store.setCardStatus(card.id, CardStatus.done);
  } else if (result == 'status:none') {
    store.setCardStatus(card.id, null);
  } else if (result == 'type:none') {
    store.setCardType(card.id, null);
  } else if (result.startsWith('type:')) {
    store.setCardType(card.id, result.substring(5));
  } else if (result == 'parent') {
    final picked = await showParentPicker(context, card, store);
    if (picked != null) {
      store.setCardParent(card.id, picked.isEmpty ? null : picked);
    }
  } else if (result == 'delete') {
    store.deleteCard(card.id);
  }
}

PopupMenuItem<String> _header(String title, VibeColors colors) => PopupMenuItem<String>(
      enabled: false,
      height: 26,
      child: Text(
        title,
        style: TextStyle(
          color: colors.textDim,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );

PopupMenuItem<String> _statusItem(
  CardStatus? current,
  CardStatus? value,
  String label,
  Color? dot,
  VibeColors colors,
) {
  final selected = current == value;
  return PopupMenuItem<String>(
    value: 'status:${value?.name ?? 'none'}',
    height: 34,
    child: Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: dot ?? Colors.transparent,
            shape: BoxShape.circle,
            border: dot == null
                ? Border.all(color: colors.textDim, width: 1)
                : null,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: TextStyle(color: colors.text, fontSize: 13))),
        if (selected) Icon(Icons.check, size: 16, color: colors.accent),
      ],
    ),
  );
}

PopupMenuItem<String> _typeItem(
  String? currentTypeId,
  String? value,
  String label,
  VibeColors colors, {
  Color? accent,
}) {
  final selected = currentTypeId == value;
  return PopupMenuItem<String>(
    value: 'type:${value ?? 'none'}',
    height: 34,
    child: Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: accent ?? colors.textDim,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: TextStyle(color: colors.text, fontSize: 13))),
        if (selected) Icon(Icons.check, size: 16, color: colors.accent),
      ],
    ),
  );
}