import 'package:material_ui/material_ui.dart';
import '../../shared/theme.dart';
import '../workspace/workspace_store.dart';
import 'card_icon.dart';
import 'card_model.dart';

Future<void> showCardTypePicker(
  BuildContext context,
  CardModel card,
  WorkspaceStore store,
) async {
  final colors = context.colors;
  final types = store.cardTypes;
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: colors.card,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Тип карточки',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: colors.textDim, size: 20),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                children: [
                  _typeTile(
                    context: ctx,
                    label: 'Без типа',
                    iconRef: 'mat:description',
                    accent: colors.textDim,
                    tintable: true,
                    selected: card.typeId == null,
                    onTap: () => Navigator.of(ctx).pop(''),
                  ),
                  ...types.map((t) => _typeTile(
                        context: ctx,
                        label: t.name,
                        iconRef: t.iconRef,
                        accent: Color(t.accentColor),
                        tintable: t.tintable,
                        selected: card.typeId == t.id,
                        onTap: () => Navigator.of(ctx).pop(t.id),
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (result == null || !context.mounted) return;
  store.setCardType(card.id, result.isEmpty ? null : result);
}

Widget _typeTile({
  required BuildContext context,
  required String label,
  required String iconRef,
  required Color accent,
  required bool tintable,
  required bool selected,
  required VoidCallback onTap,
}) {
  final colors = context.colors;
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? accent.withValues(alpha: 0.15) : null,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: selected ? accent : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: CardIcon(
                iconRef: iconRef,
                size: 18,
                color: Colors.white,
                tintable: tintable,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? accent : colors.text,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          if (selected) Icon(Icons.check, size: 16, color: accent),
        ],
      ),
    ),
  );
}