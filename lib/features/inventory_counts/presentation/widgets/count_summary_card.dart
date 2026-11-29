import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';
import 'package:casca_app/features/inventory_counts/domain/inventory_count_rules.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_widgets.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:material_ui/material_ui.dart';

const double _fourColumnsBreakpoint = 640;
const double _metaWidth = 220;
const String _hiddenValue = '—';

class CountSummaryCard extends StatelessWidget {
  const CountSummaryCard({
    super.key,
    required this.count,
    required this.pending,
    required this.showExpected,
    this.actions = const [],
  });

  final InventoryCountDetailModel count;
  final PendingQuantities pending;
  final bool showExpected;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return CascaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space5,
        children: [
          _Heading(count),
          _Metadata(count),
          _Metrics(count: count, pending: pending, showExpected: showExpected),
          if (actions.isNotEmpty) ...[
            Divider(height: 1, color: colors.border),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: CascaSpacing.space3,
              runSpacing: CascaSpacing.space2,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.count);

  final InventoryCountDetailModel count;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final category = count.categoryName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: CascaSpacing.space2,
      children: [
        Wrap(
          spacing: CascaSpacing.space2,
          runSpacing: CascaSpacing.space2,
          children: [
            CountStatusChip(count.status),
            if (count.isBlind) const CascaStatusChip(label: 'Ciego'),
            if (count.recountRound > 0)
              CascaStatusChip(
                label: 'Reconteo ${count.recountRound}',
                tone: CascaChipTone.warning,
              ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CascaSpacing.space1,
          children: [
            Text(category ?? 'Toda la sucursal', style: textTheme.titleLarge),
            Text(
              category == null
                  ? 'Conteo de todos los productos con inventario'
                  : 'Conteo por categoría, incluye sus subcategorías',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}

class _Metadata extends StatelessWidget {
  const _Metadata(this.count);

  final InventoryCountDetailModel count;

  @override
  Widget build(BuildContext context) {
    final completedAt = count.completedAt;

    return Wrap(
      spacing: CascaSpacing.space6,
      runSpacing: CascaSpacing.space3,
      children: [
        _MetaEntry(
          label: 'Inicio',
          value: formatDateTime(count.startedAt),
          detail: count.startedByName,
        ),
        if (completedAt != null)
          _MetaEntry(
            label: count.status == InventoryCountStatus.cancelled
                ? 'Cancelación'
                : 'Cierre',
            value: formatDateTime(completedAt),
            detail: count.closedByName,
          ),
        if (count.approvedByName case final approver?)
          _MetaEntry(label: 'Merma aprobada por', value: approver),
      ],
    );
  }
}

class _MetaEntry extends StatelessWidget {
  const _MetaEntry({required this.label, required this.value, this.detail});

  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: _metaWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: textTheme.bodySmall),
          Text(value, style: textTheme.titleSmall),
          if (detail case final detail?)
            Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
        ],
      ),
    );
  }
}

class _Metrics extends StatelessWidget {
  const _Metrics({
    required this.count,
    required this.pending,
    required this.showExpected,
  });

  final InventoryCountDetailModel count;
  final PendingQuantities pending;
  final bool showExpected;

  String _pieces(double units) {
    return '${formatQuantity(units)} ${units == 1 ? 'pieza' : 'piezas'}';
  }

  _MetricTile _difference({
    required String label,
    required int products,
    required double units,
    required double value,
    required Color color,
  }) {
    if (!showExpected) {
      return _MetricTile(
        label: label,
        value: _hiddenValue,
        caption: 'Ocultas hasta completar',
      );
    }
    return _MetricTile(
      label: label,
      value: '$products',
      caption: products == 0
          ? 'Sin diferencias'
          : '${_pieces(units)} · ${formatMoney(value)}',
      color: products == 0 ? null : color,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final summary = summarizeDifferences(count.items, pending);
    final units = countedUnits(count.items, pending);
    final tiles = [
      _MetricTile(
        label: 'Productos',
        value: '${count.items.length}',
        caption: count.items.length == 1 ? 'contado' : 'contados',
      ),
      _MetricTile(
        label: 'Piezas',
        value: formatQuantity(units),
        caption: units == 1 ? 'contada' : 'contadas',
      ),
      _difference(
        label: 'Faltantes',
        products: summary.shortages,
        units: summary.shortageUnits,
        value: summary.shortageValue,
        color: colors.danger,
      ),
      _difference(
        label: 'Sobrantes',
        products: summary.surpluses,
        units: summary.surplusUnits,
        value: summary.surplusValue,
        color: colors.success,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= _fourColumnsBreakpoint ? 4 : 2;
        return Column(
          spacing: CascaSpacing.space3,
          children: [
            for (var start = 0; start < tiles.length; start += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: CascaSpacing.space3,
                  children: [
                    for (final tile in tiles.skip(start).take(columns))
                      Expanded(child: tile),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.caption,
    this.color,
  });

  final String label;
  final String value;
  final String caption;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space4),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: CascaRadius.md,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CascaSpacing.space1,
        children: [
          Text(label, style: textTheme.bodySmall),
          Text(value, style: textTheme.headlineMedium?.copyWith(color: color)),
          Text(caption, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}
