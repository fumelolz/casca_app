import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/features/products/data/models/combo_model.dart';
import 'package:casca_app/features/products/domain/combo_form_rules.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_product_photo.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_icon_button.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:material_ui/material_ui.dart';

const double _photoSize = 48;
const double _handleSize = 32;

class ComboPartCard extends StatelessWidget {
  const ComboPartCard({
    super.key,
    required this.index,
    required this.part,
    required this.onEdit,
    required this.onRemove,
    required this.onAddChoice,
  });

  final int index;
  final ComboPartDraft part;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final VoidCallback onAddChoice;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: colors.textSecondary);
    final title = partTitle(part);
    final detail = partDetail(part);
    final inactive = !part.isChoice && !part.choices.first.isActive;

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space3),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: CascaRadius.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space2,
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: Semantics(
                    label: 'Mover $title',
                    child: SizedBox(
                      width: _handleSize,
                      height: _photoSize,
                      child: Center(
                        child: CascaIcon(
                          CascaIcons.arrowsDownUp,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (part.isChoice)
                Container(
                  width: _photoSize,
                  height: _photoSize,
                  decoration: BoxDecoration(
                    color: colors.backgroundHover,
                    borderRadius: CascaRadius.sm,
                  ),
                  child: Center(
                    child: CascaIcon(
                      CascaIcons.list,
                      size: CascaSpacing.space5,
                      color: colors.textSecondary,
                    ),
                  ),
                )
              else
                ComboProductPhoto(
                  paths: part.choices.first.photoPaths,
                  size: _photoSize,
                ),
              const SizedBox(width: CascaSpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleSmall),
                    if (detail.isNotEmpty)
                      Text(
                        inactive ? '$detail · Inactivo' : detail,
                        style: muted,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: CascaSpacing.space2),
              CascaIconButton(
                icon: CascaIcons.pencilSimple,
                label: 'Editar $title',
                onPressed: onEdit,
              ),
              const SizedBox(width: CascaSpacing.space1),
              CascaIconButton(
                icon: CascaIcons.trash,
                label: 'Quitar $title',
                onPressed: onRemove,
              ),
            ],
          ),
          if (part.isChoice) ...[
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: colors.border),
                borderRadius: CascaRadius.sm,
              ),
              child: Column(
                children: [
                  for (final (index, choice) in part.choices.indexed) ...[
                    if (index > 0) Divider(height: 1, color: colors.border),
                    _Choice(choice: choice),
                  ],
                ],
              ),
            ),
            if (part.choices.length < maxPartChoices)
              Align(
                alignment: Alignment.centerLeft,
                child: CascaLink(
                  label: '+ Añadir alternativa',
                  color: colors.primary,
                  onTap: onAddChoice,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.choice});

  final ComboChoiceModel choice;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(CascaSpacing.space2),
      child: Row(
        spacing: CascaSpacing.space3,
        children: [
          ComboProductPhoto(paths: choice.photoPaths),
          Expanded(
            child: Text(
              choice.isActive ? choice.name : '${choice.name} · Inactivo',
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: CascaFontWeight.medium,
              ),
            ),
          ),
          Text(
            extraPriceLabel(choice.extraPrice),
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
