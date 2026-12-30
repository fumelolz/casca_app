import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/line_options.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_optional_section.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:material_ui/material_ui.dart';

const double _samplePrice = 80;

class ModifierGroupPreview extends StatefulWidget {
  const ModifierGroupPreview({super.key, required this.group});

  final PosModifierGroupModel group;

  @override
  State<ModifierGroupPreview> createState() => _ModifierGroupPreviewState();
}

class _ModifierGroupPreviewState extends State<ModifierGroupPreview> {
  Map<String, int> _selected = const {};

  @override
  void didUpdateWidget(ModifierGroupPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final (old, group) = (oldWidget.group, widget.group);
    if (old.minSelections != group.minSelections ||
        old.maxSelections != group.maxSelections ||
        old.allowRepeat != group.allowRepeat) {
      _selected = const {};
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final group = widget.group;
    final extras = LineOptions(
      modifiers: selectedModifiers([group], _selected),
    );

    Widget amountRow(String label, double amount) => Row(
      spacing: CascaSpacing.space3,
      children: [
        Expanded(child: Text(label, style: textTheme.titleMedium)),
        Text(
          formatMoney(amount),
          style: textTheme.titleMedium?.copyWith(color: colors.primary),
        ),
      ],
    );

    return CascaCard(
      title: 'Vista previa en caja',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space3,
        children: [
          amountRow('Tu producto', _samplePrice),
          if (group.modifiers.isEmpty)
            Text(
              'Aquí verás las opciones como salen al vender.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
            )
          else
            PosModifierGroups(
              groups: [group],
              selected: _selected,
              startOpen: true,
              onChanged: (_, selected) => setState(() => _selected = selected),
            ),
          Divider(height: 1, color: colors.border),
          amountRow('Total', _samplePrice + extras.total),
        ],
      ),
    );
  }
}
