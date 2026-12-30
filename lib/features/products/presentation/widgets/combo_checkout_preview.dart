import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_option_rows.dart';
import 'package:casca_app/features/products/data/models/combo_model.dart';
import 'package:casca_app/features/products/domain/combo_form_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:material_ui/material_ui.dart';

const double _photoRatio = 2;

class ComboCheckoutPreview extends StatefulWidget {
  const ComboCheckoutPreview({
    super.key,
    required this.name,
    required this.price,
    required this.parts,
    required this.photo,
    required this.onAddPhoto,
  });

  final String name;
  final double price;
  final Map<Object, ComboPartDraft> parts;
  final Widget? photo;
  final VoidCallback onAddPhoto;

  @override
  State<ComboCheckoutPreview> createState() => _ComboCheckoutPreviewState();
}

class _ComboCheckoutPreviewState extends State<ComboCheckoutPreview> {
  final _chosen = <Object, String?>{};

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: colors.textSecondary);
    final included = includedLabel([...widget.parts.values]);
    final total = widget.parts.entries.fold(
      widget.price,
      (total, entry) =>
          total + (chosenIn(entry.value, _chosen[entry.key])?.extraPrice ?? 0),
    );

    Widget amountRow(String label, double amount) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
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
          ClipRRect(
            borderRadius: CascaRadius.md,
            child: AspectRatio(
              aspectRatio: _photoRatio,
              child: ColoredBox(
                color: colors.backgroundHover,
                child:
                    widget.photo ??
                    Center(
                      child: CascaButton(
                        label: 'Agregar foto',
                        variant: CascaButtonVariant.text,
                        onPressed: widget.onAddPhoto,
                      ),
                    ),
              ),
            ),
          ),
          amountRow(widget.name, widget.price),
          if (included.isNotEmpty) Text(included, style: muted),
          for (final MapEntry(:key, value: part) in widget.parts.entries)
            if (isAsked(part)) ...[
              Text(askedTitle(part), style: textTheme.titleSmall),
              for (final choice in part.choices) _choice(key, part, choice),
            ],
          Divider(height: 1, color: colors.border),
          amountRow('Total', total),
        ],
      ),
    );
  }

  Widget _choice(Object key, ComboPartDraft part, ComboChoiceModel choice) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final selectable = part.quantity == 1;
    final chosen =
        chosenIn(part, _chosen[key])?.sellableItemId == choice.sellableItemId;
    final row = Container(
      padding: const EdgeInsets.all(CascaSpacing.space3),
      decoration: posChoiceDecoration(colors, chosen: chosen),
      child: Row(
        spacing: CascaSpacing.space3,
        children: [
          if (selectable) PosChoiceMark(onlyOne: true, checked: chosen),
          Expanded(child: Text(choice.name, style: textTheme.bodyMedium)),
          Text(
            extraPriceLabel(choice.extraPrice),
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
    if (!selectable) return row;

    return Semantics(
      button: true,
      selected: chosen,
      child: CascaPressable(
        onTap: () => setState(
          () => _chosen[key] = chosen && !part.isRequired
              ? null
              : choice.sellableItemId,
        ),
        child: row,
      ),
    );
  }
}
