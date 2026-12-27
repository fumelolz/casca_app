import 'package:casca_app/core/referrers/referrer_models.dart';

class PendingSale {
  const PendingSale({
    required this.id,
    required this.saleKey,
    required this.offlineNumber,
    required this.soldOn,
    required this.totalCents,
    required this.request,
    this.problem,
  });

  final int id;
  final String saleKey;
  final String offlineNumber;
  final DateTime soldOn;
  final int totalCents;
  final Map<String, dynamic> request;
  final String? problem;

  bool get hasProblem => problem != null;
}

class PendingSaleDraft {
  const PendingSaleDraft({
    required this.saleKey,
    required this.cashRegisterName,
    required this.shiftId,
    required this.soldOn,
    required this.totalCents,
    required this.cashReceivedCents,
    required this.items,
    required this.soldStock,
    this.referrer,
  });

  final String saleKey;
  final String cashRegisterName;
  final String shiftId;
  final DateTime soldOn;
  final int totalCents;
  final int cashReceivedCents;
  final List<Map<String, dynamic>> items;
  final Map<String, double> soldStock;
  final ReferrerModel? referrer;
}

typedef SalesOwner = ({String accountId, String storeId});
