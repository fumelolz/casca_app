class SaleReturnLineRequest {
  const SaleReturnLineRequest({
    required this.saleItemId,
    required this.quantity,
    required this.restock,
  });

  final String saleItemId;
  final double quantity;
  final bool restock;

  Map<String, Object?> toJson() => {
    'saleItemId': saleItemId,
    'quantity': quantity,
    'restock': restock,
  };
}

class SaleReturnRefundRequest {
  const SaleReturnRefundRequest({required this.method, required this.amount});

  final int method;
  final double amount;

  Map<String, Object?> toJson() => {'method': method, 'amount': amount};
}

class SaleReturnRequest {
  const SaleReturnRequest({
    required this.reason,
    required this.lines,
    required this.refunds,
    required this.externalRefundConfirmed,
  });

  final String reason;
  final List<SaleReturnLineRequest> lines;
  final List<SaleReturnRefundRequest> refunds;
  final bool externalRefundConfirmed;

  Map<String, Object?> toJson() => {
    'reason': reason,
    'lines': [for (final line in lines) line.toJson()],
    'refunds': [for (final refund in refunds) refund.toJson()],
    'externalRefundConfirmed': externalRefundConfirmed,
  };
}
