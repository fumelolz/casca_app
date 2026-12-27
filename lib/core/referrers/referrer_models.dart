double _amount(Object? value) => (value as num?)?.toDouble() ?? 0;

List<T> _items<T>(Object? value, T Function(Map<String, dynamic>) fromJson) {
  return [
    for (final item in (value as List<Object?>?) ?? const [])
      fromJson(item as Map<String, dynamic>),
  ];
}

class ReferrerModel {
  const ReferrerModel({
    required this.id,
    required this.name,
    required this.ratePercent,
    required this.active,
    this.phone,
    this.notes,
    this.balance,
  });

  factory ReferrerModel.fromJson(Map<String, dynamic> json) {
    return ReferrerModel(
      id: json['id'] as String,
      name: json['name'] as String,
      ratePercent: _amount(json['ratePercent']),
      active: json['active'] as bool? ?? true,
      phone: json['phone'] as String?,
      notes: json['notes'] as String?,
      balance: (json['balance'] as num?)?.toDouble(),
    );
  }

  final String id;
  final String name;
  final double ratePercent;
  final bool active;
  final String? phone;
  final String? notes;
  final double? balance;
}

class CommissionModel {
  const CommissionModel({
    required this.id,
    required this.saleNumber,
    required this.soldAt,
    required this.saleTotal,
    required this.ratePercent,
    required this.amount,
  });

  factory CommissionModel.fromJson(Map<String, dynamic> json) {
    return CommissionModel(
      id: json['id'] as String,
      saleNumber: json['saleNumber'] as String,
      soldAt: DateTime.parse(json['soldOnUtc'] as String),
      saleTotal: _amount(json['saleTotal']),
      ratePercent: _amount(json['ratePercent']),
      amount: _amount(json['amount']),
    );
  }

  final String id;
  final String saleNumber;
  final DateTime soldAt;
  final double saleTotal;
  final double ratePercent;
  final double amount;
}

class CommissionAdjustmentModel {
  const CommissionAdjustmentModel({
    required this.id,
    required this.saleNumber,
    required this.reason,
    required this.amount,
  });

  factory CommissionAdjustmentModel.fromJson(Map<String, dynamic> json) {
    return CommissionAdjustmentModel(
      id: json['id'] as String,
      saleNumber: json['saleNumber'] as String,
      reason: json['reason'] as int,
      amount: _amount(json['amount']),
    );
  }

  final String id;
  final String saleNumber;
  final int reason;
  final double amount;
}

class ReferrerAccountModel {
  const ReferrerAccountModel({
    required this.referrer,
    required this.balance,
    required this.commissions,
    required this.adjustments,
  });

  factory ReferrerAccountModel.fromJson(Map<String, dynamic> json) {
    return ReferrerAccountModel(
      referrer: ReferrerModel.fromJson(
        json['referrer'] as Map<String, dynamic>,
      ),
      balance: _amount(json['balance']),
      commissions: _items(json['commissions'], CommissionModel.fromJson),
      adjustments: _items(
        json['adjustments'],
        CommissionAdjustmentModel.fromJson,
      ),
    );
  }

  final ReferrerModel referrer;
  final double balance;
  final List<CommissionModel> commissions;
  final List<CommissionAdjustmentModel> adjustments;
}

class CommissionSettlementModel {
  const CommissionSettlementModel({
    required this.id,
    required this.referrerName,
    required this.commissionsTotal,
    required this.paidAmount,
    required this.method,
    required this.createdBy,
    required this.createdAt,
    required this.commissions,
    required this.adjustments,
    this.reference,
    this.cashRegisterName,
  });

  factory CommissionSettlementModel.fromJson(Map<String, dynamic> json) {
    return CommissionSettlementModel(
      id: json['id'] as String,
      referrerName: json['referrerName'] as String,
      commissionsTotal: _amount(json['commissionsTotal']),
      paidAmount: _amount(json['paidAmount']),
      method: json['method'] as int,
      reference: json['reference'] as String?,
      cashRegisterName: json['cashRegisterName'] as String?,
      createdBy: json['createdByUserName'] as String? ?? '',
      createdAt: DateTime.parse(json['createdOnUtc'] as String),
      commissions: _items(json['commissions'], CommissionModel.fromJson),
      adjustments: _items(
        json['adjustments'],
        CommissionAdjustmentModel.fromJson,
      ),
    );
  }

  final String id;
  final String referrerName;
  final double commissionsTotal;
  final double paidAmount;
  final int method;
  final String? reference;
  final String? cashRegisterName;
  final String createdBy;
  final DateTime createdAt;
  final List<CommissionModel> commissions;
  final List<CommissionAdjustmentModel> adjustments;
}

class SaleCommissionModel {
  const SaleCommissionModel({
    required this.id,
    required this.referrerId,
    required this.referrerName,
    required this.ratePercent,
    required this.amount,
    required this.discounted,
    required this.status,
  });

  static SaleCommissionModel? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return SaleCommissionModel(
      id: json['id'] as String,
      referrerId: json['referrerId'] as String,
      referrerName: json['referrerName'] as String,
      ratePercent: _amount(json['ratePercent']),
      amount: _amount(json['amount']),
      discounted: _amount(json['discounted']),
      status: json['status'] as int,
    );
  }

  final String id;
  final String referrerId;
  final String referrerName;
  final double ratePercent;
  final double amount;
  final double discounted;
  final int status;
}
