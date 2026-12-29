import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../shared/theme.dart';
import '../cards/card_icon.dart';
import '../workspace/workspace_store.dart';

class PrimaryTypesBar extends StatelessWidget {
  const PrimaryTypesBar({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<WorkspaceStore>();
    final colors = context.colors;
    final types = store.cardTypes.where((t) => t.isMain).toList();
    if (types.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.cardBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: types.map((t) {
          final accent = Color(t.accentColor);
          return Tooltip(
            message: 'Создать: ${t.name}',
            child: InkWell(
              onTap: () => store.createCardWithType(t.id),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: CardIcon(
                      iconRef: t.iconRef,
                      size: 17,
                      color: Colors.white,
                      tintable: t.tintable,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}