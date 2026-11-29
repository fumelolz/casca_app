import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';
import 'package:casca_app/features/inventory_counts/domain/inventory_count_rules.dart';
import 'package:casca_app/features/inventory_counts/presentation/providers/inventory_count_editor_provider.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_widgets.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:material_ui/material_ui.dart';

const int _visibleUncounted = 6;
const int _unspecifiedReason = 0;

class CompleteCountChoice {
  const CompleteCountChoice({
    required this.countMissingAsZero,
    this.defaultLossReason,
  });

  final bool countMissingAsZero;
  final int? defaultLossReason;
}

String _products(int count) {
  return '$count ${count == 1 ? 'producto' : 'productos'}';
}

class CompleteCountModal extends StatefulWidget {
  const CompleteCountModal({
    super.key,
    required this.preview,
    required this.canApprove,
  });

  final CompletionPreview preview;
  final bool canApprove;

  @override
  State<CompleteCountModal> createState() => _CompleteCountModalState();
}

class _CompleteCountModalState extends State<CompleteCountModal> {
  bool _missingAsZero = false;
  int _reason = _unspecifiedReason;

  @override
  Widget build(BuildContext context) {
    final preview = widget.preview;
    final summary = preview.summary;
    final uncounted = preview.uncounted;
    final threshold = preview.approvalThreshold;
    final shrinkage =
        summary.shortageValue +
        (_missingAsZero ? valueOfUncounted(uncounted) : 0);
    final requiresApproval = needsApproval(shrinkage, threshold);
    final blocked = requiresApproval && !widget.canApprove;
    final asksReason =
        summary.shortages > 0 || (_missingAsZero && uncounted.isNotEmpty);
    final textTheme = Theme.of(context).textTheme;

    return CascaModal(
      title: 'Completar conteo',
      actions: [
        CascaButton(
          label: 'Volver',
          variant: CascaButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        CascaButton(
          label: _missingAsZero
              ? 'Completar y dar de baja lo no contado'
              : 'Completar conteo',
          variant: _missingAsZero
              ? CascaButtonVariant.danger
              : CascaButtonVariant.primary,
          onPressed: blocked
              ? null
              : () => Navigator.of(context).pop(
                  CompleteCountChoice(
                    countMissingAsZero: _missingAsZero,
                    defaultLossReason:
                        asksReason && _reason != _unspecifiedReason
                        ? _reason
                        : null,
                  ),
                ),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          if (summary.withDifference == 0)
            const CountNotice(
              'Lo contado coincide con el sistema. El inventario no cambiará.',
              tone: CascaChipTone.success,
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: CascaSpacing.space2,
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: CascaSpacing.space3,
                    children: [
                      Expanded(
                        child: _ValueTile(
                          label: 'Faltante',
                          value: summary.shortageValue,
                          detail:
                              '${_products(summary.shortages)} · '
                              '${formatQuantity(summary.shortageUnits)} pzas',
                          tone: CascaChipTone.danger,
                        ),
                      ),
                      Expanded(
                        child: _ValueTile(
                          label: 'Sobrante',
                          value: summary.surplusValue,
                          detail:
                              '${_products(summary.surpluses)} · '
                              '${formatQuantity(summary.surplusUnits)} pzas',
                          tone: CascaChipTone.success,
                        ),
                      ),
                    ],
                  ),
                ),
                Text('Valuado a costo promedio.', style: textTheme.bodySmall),
              ],
            ),
          if (uncounted.isNotEmpty) ...[
            _UncountedList(uncounted),
            CountOption(
              title: 'Dar de baja lo no contado',
              description:
                  '${preview.categoryName == null ? 'Úsalo solo si contaste toda la sucursal.' : 'Solo se consideran los productos de la categoría ${preview.categoryName} y sus subcategorías.'} '
                  'La existencia de estos productos quedará en 0.',
              value: _missingAsZero,
              onChanged: (value) => setState(() => _missingAsZero = value),
            ),
          ],
          if (asksReason)
            CountField(
              label: 'Motivo de los faltantes',
              hint: 'Queda registrado para el reporte de merma. Es opcional.',
              child: CascaSelect<int>(
                value: _reason,
                options: [
                  const CascaSelectOption(
                    value: _unspecifiedReason,
                    label: 'Sin especificar',
                  ),
                  for (final entry in lossReasonLabels.entries)
                    CascaSelectOption(value: entry.key, label: entry.value),
                ],
                onChanged: (value) => setState(() => _reason = value),
              ),
            ),
          if (requiresApproval)
            CountNotice(
              blocked
                  ? 'La merma de ${formatMoney(shrinkage)} supera el umbral de '
                        '${formatMoney(threshold!)}. Un usuario con permiso '
                        'para aprobar conteos debe completarlo.'
                  : 'La merma supera el umbral de ${formatMoney(threshold!)}. '
                        'Al completar quedará registrado que tú lo aprobaste.',
              tone: blocked ? CascaChipTone.danger : CascaChipTone.warning,
            ),
          Text('Esta acción no se puede deshacer.', style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _ValueTile extends StatelessWidget {
  const _ValueTile({
    required this.label,
    required this.value,
    required this.detail,
    required this.tone,
  });

  final String label;
  final double value;
  final String detail;
  final CascaChipTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final (background, foreground) = tone == CascaChipTone.danger
        ? (colors.dangerSoft, colors.danger)
        : (colors.successSoft, colors.success);

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: CascaRadius.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CascaSpacing.space1,
        children: [
          Text(
            label,
            style: textTheme.labelMedium?.copyWith(color: foreground),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatMoney(value),
              style: textTheme.titleLarge?.copyWith(color: foreground),
            ),
          ),
          Text(detail, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _UncountedList extends StatelessWidget {
  const _UncountedList(this.items);

  final List<UncountedItemModel> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final hidden = items.length - _visibleUncounted;

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space3),
      decoration: BoxDecoration(
        borderRadius: CascaRadius.md,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space2,
        children: [
          Text(
            items.length == 1
                ? '1 producto con existencia no se contó'
                : '${items.length} productos con existencia no se contaron',
            style: textTheme.titleSmall?.copyWith(color: colors.warning),
          ),
          Text(
            'El sistema registra ${formatMoney(valueOfUncounted(items))} en '
            'existencia de estos productos.',
            style: textTheme.bodySmall,
          ),
          for (final item in items.take(_visibleUncounted))
            Row(
              spacing: CascaSpacing.space3,
              children: [
                Expanded(
                  child: Text(
                    item.variantName == null
                        ? item.productName
                        : '${item.productName} · ${item.variantName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium,
                  ),
                ),
                Text(
                  '${formatQuantity(item.quantity)} pzas',
                  style: textTheme.bodySmall,
                ),
                Text(
                  formatMoney(item.quantity * item.unitCost),
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          if (hidden > 0) Text('y $hidden más', style: textTheme.bodySmall),
        ],
      ),
    );
  }
}
