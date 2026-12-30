import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';

const String comboUnitName = 'Combo';

double _amount(Object? value) => (value as num?)?.toDouble() ?? 0;

class ComboPieceSummary {
  const ComboPieceSummary({
    required this.name,
    required this.quantity,
    this.extraPrice = 0,
    this.modifiers = const [],
    this.note,
  });

  final String name;
  final int quantity;
  final double extraPrice;
  final List<TicketModifier> modifiers;
  final String? note;
}

typedef ComboDetail = ({String text, double price});

List<ComboDetail> comboPieceDetails(List<ComboPieceSummary> pieces) => [
  for (final piece in pieces) ...[
    (
      text: formatCounted(piece.quantity, piece.name),
      price: piece.extraPrice * piece.quantity,
    ),
    for (final modifier in piece.modifiers)
      (text: '· ${modifier.label}', price: modifier.total * piece.quantity),
    if (piece.note case final note? when note.isNotEmpty)
      (text: '· Nota: $note', price: 0),
  ],
];

String comboSummary(List<ComboPieceSummary> pieces) => [
  for (final piece in pieces)
    if ([
          for (final modifier in piece.modifiers) modifier.label,
          if (piece.note case final note? when note.isNotEmpty) 'Nota: $note',
        ]
        case final extras when extras.isNotEmpty)
      '${formatCounted(piece.quantity, piece.name)} (${extras.join(', ')})'
    else
      formatCounted(piece.quantity, piece.name),
].join(' · ');

class SaleComboModel {
  const SaleComboModel({
    required this.id,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    required this.total,
    this.returnedQuantity = 0,
    this.pieces = const [],
  });

  static List<SaleComboModel> listFrom(Map<String, dynamic> sale) {
    final items = (sale['items'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    return [
      for (final combo
          in (sale['combos'] as List? ?? const []).cast<Map<String, dynamic>>())
        SaleComboModel(
          id: combo['id'] as String,
          name: combo['name'] as String? ?? '',
          unitPrice: _amount(combo['unitPrice']),
          quantity: _amount(combo['quantity']),
          total: _amount(combo['total']),
          returnedQuantity: _amount(combo['returnedQuantity']),
          pieces: [
            for (final item in items)
              if (item['saleComboId'] == combo['id'])
                ComboPieceSummary(
                  name: item['displayName'] as String? ?? '',
                  quantity:
                      (_amount(item['quantity']) / _amount(combo['quantity']))
                          .round(),
                  extraPrice: _amount(item['comboExtraPrice']),
                  modifiers: TicketModifier.listFrom(item['modifiers']),
                  note: item['note'] as String?,
                ),
          ],
        ),
    ];
  }

  final String id;
  final String name;
  final double unitPrice;
  final double quantity;
  final double total;
  final double returnedQuantity;
  final List<ComboPieceSummary> pieces;

  double get remainingQuantity => quantity - returnedQuantity;

  TicketItem get ticketItem => TicketItem(
    name: name,
    quantity: quantity,
    unitPrice: unitPrice,
    total: total,
    modifiers: [
      for (final (:text, :price) in comboPieceDetails(pieces))
        TicketModifier(name: text, price: price),
    ],
  );
}
