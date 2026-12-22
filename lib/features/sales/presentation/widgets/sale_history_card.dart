import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/domain/sale_history_rules.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:material_ui/material_ui.dart';

const double _iconSize = 18;
const double _railWidth = 24;
const double _lineWidth = 2;
const double _stackedBelow = 420;

String _methodIcon(int? method) {
  return switch (method) {
    0 => CascaIcons.money,
    1 => CascaIcons.bank,
    3 || 4 => CascaIcons.creditCard,
    _ => CascaIcons.wallet,
  };
}

String _icon(SaleHistoryEntryModel entry) {
  return switch (entry.type) {
    historySaleCreated => CascaIcons.plus,
    historyCancelled => CascaIcons.xmark,
    historyReturned => CascaIcons.arrowLeft,
    _ => _methodIcon(entry.method),
  };
}

class SaleHistoryCard extends StatelessWidget {
  const SaleHistoryCard({super.key, required this.history});

  final List<SaleHistoryEntryModel> history;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return CascaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Row(
            spacing: CascaSpacing.space2,
            children: [
              CascaIcon(CascaIcons.clock, size: _iconSize),
              Flexible(child: Text('Historial', style: textTheme.titleMedium)),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, entry) in history.indexed)
                _HistoryEntry(
                  entry: entry,
                  isLast: index == history.length - 1,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryEntry extends StatelessWidget {
  const _HistoryEntry({required this.entry, required this.isLast});

  final SaleHistoryEntryModel entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final secondary = textTheme.bodySmall?.copyWith(
      color: colors.textSecondary,
    );
    final iconColor = entry.type == historyCancelled
        ? colors.danger
        : colors.primary;

    return Stack(
      children: [
        if (!isLast)
          Positioned(
            left: (_railWidth - _lineWidth) / 2,
            top: _iconSize + CascaSpacing.space1,
            bottom: CascaSpacing.space1,
            child: Container(width: _lineWidth, color: colors.border),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : CascaSpacing.space4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CascaSpacing.space3,
            children: [
              SizedBox(
                width: _railWidth,
                child: Center(
                  child: CascaIcon(
                    _icon(entry),
                    size: _iconSize,
                    color: iconColor,
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final texts = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          saleHistoryTitle(entry),
                          style: textTheme.bodyMedium,
                        ),
                        Text(saleHistorySubtitle(entry), style: secondary),
                      ],
                    );
                    final date = Text(
                      formatRelativeDateTime(entry.occurredAt),
                      style: secondary,
                    );
                    if (constraints.maxWidth < _stackedBelow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: CascaSpacing.space1,
                        children: [texts, date],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: CascaSpacing.space3,
                      children: [
                        Expanded(child: texts),
                        date,
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
