import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/domain/sale_history_rules.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_timeline.dart';
import 'package:material_ui/material_ui.dart';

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
    return CascaTimelineCard(
      entries: [
        for (final entry in history)
          CascaTimelineEntry(
            icon: _icon(entry),
            title: saleHistoryTitle(entry),
            subtitle: saleHistorySubtitle(entry),
            occurredAt: entry.occurredAt,
            danger: entry.type == historyCancelled,
          ),
      ],
    );
  }
}
