// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $StoredValuesTable extends StoredValues
    with TableInfo<$StoredValuesTable, StoredValue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StoredValuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stored_values';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredValue> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  StoredValue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredValue(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $StoredValuesTable createAlias(String alias) {
    return $StoredValuesTable(attachedDatabase, alias);
  }
}

class StoredValue extends DataClass implements Insertable<StoredValue> {
  final String key;
  final String value;
  const StoredValue({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  StoredValuesCompanion toCompanion(bool nullToAbsent) {
    return StoredValuesCompanion(key: Value(key), value: Value(value));
  }

  factory StoredValue.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredValue(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  StoredValue copyWith({String? key, String? value}) =>
      StoredValue(key: key ?? this.key, value: value ?? this.value);
  StoredValue copyWithCompanion(StoredValuesCompanion data) {
    return StoredValue(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredValue(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredValue &&
          other.key == this.key &&
          other.value == this.value);
}

class StoredValuesCompanion extends UpdateCompanion<StoredValue> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const StoredValuesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StoredValuesCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<StoredValue> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StoredValuesCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return StoredValuesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoredValuesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedProductsTable extends SavedProducts
    with TableInfo<$SavedProductsTable, SavedProduct> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedProductsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stockIdMeta = const VerificationMeta(
    'stockId',
  );
  @override
  late final GeneratedColumn<String> stockId = GeneratedColumn<String>(
    'stock_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<double> quantity = GeneratedColumn<double>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<String> data = GeneratedColumn<String>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, stockId, quantity, data];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_products';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedProduct> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('stock_id')) {
      context.handle(
        _stockIdMeta,
        stockId.isAcceptableOrUnknown(data['stock_id']!, _stockIdMeta),
      );
    } else if (isInserting) {
      context.missing(_stockIdMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedProduct map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedProduct(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      stockId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stock_id'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quantity'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data'],
      )!,
    );
  }

  @override
  $SavedProductsTable createAlias(String alias) {
    return $SavedProductsTable(attachedDatabase, alias);
  }
}

class SavedProduct extends DataClass implements Insertable<SavedProduct> {
  final String id;
  final String stockId;
  final double quantity;
  final String data;
  const SavedProduct({
    required this.id,
    required this.stockId,
    required this.quantity,
    required this.data,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['stock_id'] = Variable<String>(stockId);
    map['quantity'] = Variable<double>(quantity);
    map['data'] = Variable<String>(data);
    return map;
  }

  SavedProductsCompanion toCompanion(bool nullToAbsent) {
    return SavedProductsCompanion(
      id: Value(id),
      stockId: Value(stockId),
      quantity: Value(quantity),
      data: Value(data),
    );
  }

  factory SavedProduct.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedProduct(
      id: serializer.fromJson<String>(json['id']),
      stockId: serializer.fromJson<String>(json['stockId']),
      quantity: serializer.fromJson<double>(json['quantity']),
      data: serializer.fromJson<String>(json['data']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'stockId': serializer.toJson<String>(stockId),
      'quantity': serializer.toJson<double>(quantity),
      'data': serializer.toJson<String>(data),
    };
  }

  SavedProduct copyWith({
    String? id,
    String? stockId,
    double? quantity,
    String? data,
  }) => SavedProduct(
    id: id ?? this.id,
    stockId: stockId ?? this.stockId,
    quantity: quantity ?? this.quantity,
    data: data ?? this.data,
  );
  SavedProduct copyWithCompanion(SavedProductsCompanion data) {
    return SavedProduct(
      id: data.id.present ? data.id.value : this.id,
      stockId: data.stockId.present ? data.stockId.value : this.stockId,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      data: data.data.present ? data.data.value : this.data,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedProduct(')
          ..write('id: $id, ')
          ..write('stockId: $stockId, ')
          ..write('quantity: $quantity, ')
          ..write('data: $data')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, stockId, quantity, data);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedProduct &&
          other.id == this.id &&
          other.stockId == this.stockId &&
          other.quantity == this.quantity &&
          other.data == this.data);
}

class SavedProductsCompanion extends UpdateCompanion<SavedProduct> {
  final Value<String> id;
  final Value<String> stockId;
  final Value<double> quantity;
  final Value<String> data;
  final Value<int> rowid;
  const SavedProductsCompanion({
    this.id = const Value.absent(),
    this.stockId = const Value.absent(),
    this.quantity = const Value.absent(),
    this.data = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedProductsCompanion.insert({
    required String id,
    required String stockId,
    required double quantity,
    required String data,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       stockId = Value(stockId),
       quantity = Value(quantity),
       data = Value(data);
  static Insertable<SavedProduct> custom({
    Expression<String>? id,
    Expression<String>? stockId,
    Expression<double>? quantity,
    Expression<String>? data,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (stockId != null) 'stock_id': stockId,
      if (quantity != null) 'quantity': quantity,
      if (data != null) 'data': data,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedProductsCompanion copyWith({
    Value<String>? id,
    Value<String>? stockId,
    Value<double>? quantity,
    Value<String>? data,
    Value<int>? rowid,
  }) {
    return SavedProductsCompanion(
      id: id ?? this.id,
      stockId: stockId ?? this.stockId,
      quantity: quantity ?? this.quantity,
      data: data ?? this.data,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (stockId.present) {
      map['stock_id'] = Variable<String>(stockId.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedProductsCompanion(')
          ..write('id: $id, ')
          ..write('stockId: $stockId, ')
          ..write('quantity: $quantity, ')
          ..write('data: $data, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingSalesTable extends PendingSales
    with TableInfo<$PendingSalesTable, PendingSaleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingSalesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _saleKeyMeta = const VerificationMeta(
    'saleKey',
  );
  @override
  late final GeneratedColumn<String> saleKey = GeneratedColumn<String>(
    'sale_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _offlineNumberMeta = const VerificationMeta(
    'offlineNumber',
  );
  @override
  late final GeneratedColumn<String> offlineNumber = GeneratedColumn<String>(
    'offline_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storeIdMeta = const VerificationMeta(
    'storeId',
  );
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
    'store_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _soldOnUtcMeta = const VerificationMeta(
    'soldOnUtc',
  );
  @override
  late final GeneratedColumn<String> soldOnUtc = GeneratedColumn<String>(
    'sold_on_utc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalCentsMeta = const VerificationMeta(
    'totalCents',
  );
  @override
  late final GeneratedColumn<int> totalCents = GeneratedColumn<int>(
    'total_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requestMeta = const VerificationMeta(
    'request',
  );
  @override
  late final GeneratedColumn<String> request = GeneratedColumn<String>(
    'request',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _problemMeta = const VerificationMeta(
    'problem',
  );
  @override
  late final GeneratedColumn<String> problem = GeneratedColumn<String>(
    'problem',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    saleKey,
    offlineNumber,
    accountId,
    storeId,
    soldOnUtc,
    totalCents,
    request,
    problem,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_sales';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingSaleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sale_key')) {
      context.handle(
        _saleKeyMeta,
        saleKey.isAcceptableOrUnknown(data['sale_key']!, _saleKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_saleKeyMeta);
    }
    if (data.containsKey('offline_number')) {
      context.handle(
        _offlineNumberMeta,
        offlineNumber.isAcceptableOrUnknown(
          data['offline_number']!,
          _offlineNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_offlineNumberMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(
        _storeIdMeta,
        storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('sold_on_utc')) {
      context.handle(
        _soldOnUtcMeta,
        soldOnUtc.isAcceptableOrUnknown(data['sold_on_utc']!, _soldOnUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_soldOnUtcMeta);
    }
    if (data.containsKey('total_cents')) {
      context.handle(
        _totalCentsMeta,
        totalCents.isAcceptableOrUnknown(data['total_cents']!, _totalCentsMeta),
      );
    } else if (isInserting) {
      context.missing(_totalCentsMeta);
    }
    if (data.containsKey('request')) {
      context.handle(
        _requestMeta,
        request.isAcceptableOrUnknown(data['request']!, _requestMeta),
      );
    } else if (isInserting) {
      context.missing(_requestMeta);
    }
    if (data.containsKey('problem')) {
      context.handle(
        _problemMeta,
        problem.isAcceptableOrUnknown(data['problem']!, _problemMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingSaleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingSaleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      saleKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_key'],
      )!,
      offlineNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}offline_number'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      storeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}store_id'],
      )!,
      soldOnUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sold_on_utc'],
      )!,
      totalCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_cents'],
      )!,
      request: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request'],
      )!,
      problem: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}problem'],
      ),
    );
  }

  @override
  $PendingSalesTable createAlias(String alias) {
    return $PendingSalesTable(attachedDatabase, alias);
  }
}

class PendingSaleRow extends DataClass implements Insertable<PendingSaleRow> {
  final int id;
  final String saleKey;
  final String offlineNumber;
  final String accountId;
  final String storeId;
  final String soldOnUtc;
  final int totalCents;
  final String request;
  final String? problem;
  const PendingSaleRow({
    required this.id,
    required this.saleKey,
    required this.offlineNumber,
    required this.accountId,
    required this.storeId,
    required this.soldOnUtc,
    required this.totalCents,
    required this.request,
    this.problem,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sale_key'] = Variable<String>(saleKey);
    map['offline_number'] = Variable<String>(offlineNumber);
    map['account_id'] = Variable<String>(accountId);
    map['store_id'] = Variable<String>(storeId);
    map['sold_on_utc'] = Variable<String>(soldOnUtc);
    map['total_cents'] = Variable<int>(totalCents);
    map['request'] = Variable<String>(request);
    if (!nullToAbsent || problem != null) {
      map['problem'] = Variable<String>(problem);
    }
    return map;
  }

  PendingSalesCompanion toCompanion(bool nullToAbsent) {
    return PendingSalesCompanion(
      id: Value(id),
      saleKey: Value(saleKey),
      offlineNumber: Value(offlineNumber),
      accountId: Value(accountId),
      storeId: Value(storeId),
      soldOnUtc: Value(soldOnUtc),
      totalCents: Value(totalCents),
      request: Value(request),
      problem: problem == null && nullToAbsent
          ? const Value.absent()
          : Value(problem),
    );
  }

  factory PendingSaleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingSaleRow(
      id: serializer.fromJson<int>(json['id']),
      saleKey: serializer.fromJson<String>(json['saleKey']),
      offlineNumber: serializer.fromJson<String>(json['offlineNumber']),
      accountId: serializer.fromJson<String>(json['accountId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      soldOnUtc: serializer.fromJson<String>(json['soldOnUtc']),
      totalCents: serializer.fromJson<int>(json['totalCents']),
      request: serializer.fromJson<String>(json['request']),
      problem: serializer.fromJson<String?>(json['problem']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'saleKey': serializer.toJson<String>(saleKey),
      'offlineNumber': serializer.toJson<String>(offlineNumber),
      'accountId': serializer.toJson<String>(accountId),
      'storeId': serializer.toJson<String>(storeId),
      'soldOnUtc': serializer.toJson<String>(soldOnUtc),
      'totalCents': serializer.toJson<int>(totalCents),
      'request': serializer.toJson<String>(request),
      'problem': serializer.toJson<String?>(problem),
    };
  }

  PendingSaleRow copyWith({
    int? id,
    String? saleKey,
    String? offlineNumber,
    String? accountId,
    String? storeId,
    String? soldOnUtc,
    int? totalCents,
    String? request,
    Value<String?> problem = const Value.absent(),
  }) => PendingSaleRow(
    id: id ?? this.id,
    saleKey: saleKey ?? this.saleKey,
    offlineNumber: offlineNumber ?? this.offlineNumber,
    accountId: accountId ?? this.accountId,
    storeId: storeId ?? this.storeId,
    soldOnUtc: soldOnUtc ?? this.soldOnUtc,
    totalCents: totalCents ?? this.totalCents,
    request: request ?? this.request,
    problem: problem.present ? problem.value : this.problem,
  );
  PendingSaleRow copyWithCompanion(PendingSalesCompanion data) {
    return PendingSaleRow(
      id: data.id.present ? data.id.value : this.id,
      saleKey: data.saleKey.present ? data.saleKey.value : this.saleKey,
      offlineNumber: data.offlineNumber.present
          ? data.offlineNumber.value
          : this.offlineNumber,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      soldOnUtc: data.soldOnUtc.present ? data.soldOnUtc.value : this.soldOnUtc,
      totalCents: data.totalCents.present
          ? data.totalCents.value
          : this.totalCents,
      request: data.request.present ? data.request.value : this.request,
      problem: data.problem.present ? data.problem.value : this.problem,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingSaleRow(')
          ..write('id: $id, ')
          ..write('saleKey: $saleKey, ')
          ..write('offlineNumber: $offlineNumber, ')
          ..write('accountId: $accountId, ')
          ..write('storeId: $storeId, ')
          ..write('soldOnUtc: $soldOnUtc, ')
          ..write('totalCents: $totalCents, ')
          ..write('request: $request, ')
          ..write('problem: $problem')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    saleKey,
    offlineNumber,
    accountId,
    storeId,
    soldOnUtc,
    totalCents,
    request,
    problem,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingSaleRow &&
          other.id == this.id &&
          other.saleKey == this.saleKey &&
          other.offlineNumber == this.offlineNumber &&
          other.accountId == this.accountId &&
          other.storeId == this.storeId &&
          other.soldOnUtc == this.soldOnUtc &&
          other.totalCents == this.totalCents &&
          other.request == this.request &&
          other.problem == this.problem);
}

class PendingSalesCompanion extends UpdateCompanion<PendingSaleRow> {
  final Value<int> id;
  final Value<String> saleKey;
  final Value<String> offlineNumber;
  final Value<String> accountId;
  final Value<String> storeId;
  final Value<String> soldOnUtc;
  final Value<int> totalCents;
  final Value<String> request;
  final Value<String?> problem;
  const PendingSalesCompanion({
    this.id = const Value.absent(),
    this.saleKey = const Value.absent(),
    this.offlineNumber = const Value.absent(),
    this.accountId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.soldOnUtc = const Value.absent(),
    this.totalCents = const Value.absent(),
    this.request = const Value.absent(),
    this.problem = const Value.absent(),
  });
  PendingSalesCompanion.insert({
    this.id = const Value.absent(),
    required String saleKey,
    required String offlineNumber,
    required String accountId,
    required String storeId,
    required String soldOnUtc,
    required int totalCents,
    required String request,
    this.problem = const Value.absent(),
  }) : saleKey = Value(saleKey),
       offlineNumber = Value(offlineNumber),
       accountId = Value(accountId),
       storeId = Value(storeId),
       soldOnUtc = Value(soldOnUtc),
       totalCents = Value(totalCents),
       request = Value(request);
  static Insertable<PendingSaleRow> custom({
    Expression<int>? id,
    Expression<String>? saleKey,
    Expression<String>? offlineNumber,
    Expression<String>? accountId,
    Expression<String>? storeId,
    Expression<String>? soldOnUtc,
    Expression<int>? totalCents,
    Expression<String>? request,
    Expression<String>? problem,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (saleKey != null) 'sale_key': saleKey,
      if (offlineNumber != null) 'offline_number': offlineNumber,
      if (accountId != null) 'account_id': accountId,
      if (storeId != null) 'store_id': storeId,
      if (soldOnUtc != null) 'sold_on_utc': soldOnUtc,
      if (totalCents != null) 'total_cents': totalCents,
      if (request != null) 'request': request,
      if (problem != null) 'problem': problem,
    });
  }

  PendingSalesCompanion copyWith({
    Value<int>? id,
    Value<String>? saleKey,
    Value<String>? offlineNumber,
    Value<String>? accountId,
    Value<String>? storeId,
    Value<String>? soldOnUtc,
    Value<int>? totalCents,
    Value<String>? request,
    Value<String?>? problem,
  }) {
    return PendingSalesCompanion(
      id: id ?? this.id,
      saleKey: saleKey ?? this.saleKey,
      offlineNumber: offlineNumber ?? this.offlineNumber,
      accountId: accountId ?? this.accountId,
      storeId: storeId ?? this.storeId,
      soldOnUtc: soldOnUtc ?? this.soldOnUtc,
      totalCents: totalCents ?? this.totalCents,
      request: request ?? this.request,
      problem: problem ?? this.problem,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (saleKey.present) {
      map['sale_key'] = Variable<String>(saleKey.value);
    }
    if (offlineNumber.present) {
      map['offline_number'] = Variable<String>(offlineNumber.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (soldOnUtc.present) {
      map['sold_on_utc'] = Variable<String>(soldOnUtc.value);
    }
    if (totalCents.present) {
      map['total_cents'] = Variable<int>(totalCents.value);
    }
    if (request.present) {
      map['request'] = Variable<String>(request.value);
    }
    if (problem.present) {
      map['problem'] = Variable<String>(problem.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingSalesCompanion(')
          ..write('id: $id, ')
          ..write('saleKey: $saleKey, ')
          ..write('offlineNumber: $offlineNumber, ')
          ..write('accountId: $accountId, ')
          ..write('storeId: $storeId, ')
          ..write('soldOnUtc: $soldOnUtc, ')
          ..write('totalCents: $totalCents, ')
          ..write('request: $request, ')
          ..write('problem: $problem')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $StoredValuesTable storedValues = $StoredValuesTable(this);
  late final $SavedProductsTable savedProducts = $SavedProductsTable(this);
  late final $PendingSalesTable pendingSales = $PendingSalesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    storedValues,
    savedProducts,
    pendingSales,
  ];
}

typedef $$StoredValuesTableCreateCompanionBuilder =
    StoredValuesCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$StoredValuesTableUpdateCompanionBuilder =
    StoredValuesCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$StoredValuesTableFilterComposer
    extends Composer<_$AppDatabase, $StoredValuesTable> {
  $$StoredValuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StoredValuesTableOrderingComposer
    extends Composer<_$AppDatabase, $StoredValuesTable> {
  $$StoredValuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StoredValuesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StoredValuesTable> {
  $$StoredValuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$StoredValuesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StoredValuesTable,
          StoredValue,
          $$StoredValuesTableFilterComposer,
          $$StoredValuesTableOrderingComposer,
          $$StoredValuesTableAnnotationComposer,
          $$StoredValuesTableCreateCompanionBuilder,
          $$StoredValuesTableUpdateCompanionBuilder,
          (
            StoredValue,
            BaseReferences<_$AppDatabase, $StoredValuesTable, StoredValue>,
          ),
          StoredValue,
          PrefetchHooks Function()
        > {
  $$StoredValuesTableTableManager(_$AppDatabase db, $StoredValuesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StoredValuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StoredValuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StoredValuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => StoredValuesCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => StoredValuesCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StoredValuesTable, StoredValue>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StoredValuesTable,
                    StoredValue
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StoredValuesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StoredValuesTable,
      StoredValue,
      $$StoredValuesTableFilterComposer,
      $$StoredValuesTableOrderingComposer,
      $$StoredValuesTableAnnotationComposer,
      $$StoredValuesTableCreateCompanionBuilder,
      $$StoredValuesTableUpdateCompanionBuilder,
      (
        StoredValue,
        BaseReferences<_$AppDatabase, $StoredValuesTable, StoredValue>,
      ),
      StoredValue,
      PrefetchHooks Function()
    >;
typedef $$SavedProductsTableCreateCompanionBuilder =
    SavedProductsCompanion Function({
      required String id,
      required String stockId,
      required double quantity,
      required String data,
      Value<int> rowid,
    });
typedef $$SavedProductsTableUpdateCompanionBuilder =
    SavedProductsCompanion Function({
      Value<String> id,
      Value<String> stockId,
      Value<double> quantity,
      Value<String> data,
      Value<int> rowid,
    });

class $$SavedProductsTableFilterComposer
    extends Composer<_$AppDatabase, $SavedProductsTable> {
  $$SavedProductsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stockId => $composableBuilder(
    column: $table.stockId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SavedProductsTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedProductsTable> {
  $$SavedProductsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stockId => $composableBuilder(
    column: $table.stockId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SavedProductsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedProductsTable> {
  $$SavedProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get stockId =>
      $composableBuilder(column: $table.stockId, builder: (column) => column);

  GeneratedColumn<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);
}

class $$SavedProductsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavedProductsTable,
          SavedProduct,
          $$SavedProductsTableFilterComposer,
          $$SavedProductsTableOrderingComposer,
          $$SavedProductsTableAnnotationComposer,
          $$SavedProductsTableCreateCompanionBuilder,
          $$SavedProductsTableUpdateCompanionBuilder,
          (
            SavedProduct,
            BaseReferences<_$AppDatabase, $SavedProductsTable, SavedProduct>,
          ),
          SavedProduct,
          PrefetchHooks Function()
        > {
  $$SavedProductsTableTableManager(_$AppDatabase db, $SavedProductsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> stockId = const Value.absent(),
                Value<double> quantity = const Value.absent(),
                Value<String> data = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedProductsCompanion(
                id: id,
                stockId: stockId,
                quantity: quantity,
                data: data,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String stockId,
                required double quantity,
                required String data,
                Value<int> rowid = const Value.absent(),
              }) => SavedProductsCompanion.insert(
                id: id,
                stockId: stockId,
                quantity: quantity,
                data: data,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedProductsTable, SavedProduct>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SavedProductsTable,
                    SavedProduct
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SavedProductsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavedProductsTable,
      SavedProduct,
      $$SavedProductsTableFilterComposer,
      $$SavedProductsTableOrderingComposer,
      $$SavedProductsTableAnnotationComposer,
      $$SavedProductsTableCreateCompanionBuilder,
      $$SavedProductsTableUpdateCompanionBuilder,
      (
        SavedProduct,
        BaseReferences<_$AppDatabase, $SavedProductsTable, SavedProduct>,
      ),
      SavedProduct,
      PrefetchHooks Function()
    >;
typedef $$PendingSalesTableCreateCompanionBuilder =
    PendingSalesCompanion Function({
      Value<int> id,
      required String saleKey,
      required String offlineNumber,
      required String accountId,
      required String storeId,
      required String soldOnUtc,
      required int totalCents,
      required String request,
      Value<String?> problem,
    });
typedef $$PendingSalesTableUpdateCompanionBuilder =
    PendingSalesCompanion Function({
      Value<int> id,
      Value<String> saleKey,
      Value<String> offlineNumber,
      Value<String> accountId,
      Value<String> storeId,
      Value<String> soldOnUtc,
      Value<int> totalCents,
      Value<String> request,
      Value<String?> problem,
    });

class $$PendingSalesTableFilterComposer
    extends Composer<_$AppDatabase, $PendingSalesTable> {
  $$PendingSalesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get saleKey => $composableBuilder(
    column: $table.saleKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get offlineNumber => $composableBuilder(
    column: $table.offlineNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get storeId => $composableBuilder(
    column: $table.storeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get soldOnUtc => $composableBuilder(
    column: $table.soldOnUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalCents => $composableBuilder(
    column: $table.totalCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get request => $composableBuilder(
    column: $table.request,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get problem => $composableBuilder(
    column: $table.problem,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingSalesTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingSalesTable> {
  $$PendingSalesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get saleKey => $composableBuilder(
    column: $table.saleKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get offlineNumber => $composableBuilder(
    column: $table.offlineNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get storeId => $composableBuilder(
    column: $table.storeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get soldOnUtc => $composableBuilder(
    column: $table.soldOnUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCents => $composableBuilder(
    column: $table.totalCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get request => $composableBuilder(
    column: $table.request,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get problem => $composableBuilder(
    column: $table.problem,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingSalesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingSalesTable> {
  $$PendingSalesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get saleKey =>
      $composableBuilder(column: $table.saleKey, builder: (column) => column);

  GeneratedColumn<String> get offlineNumber => $composableBuilder(
    column: $table.offlineNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<String> get soldOnUtc =>
      $composableBuilder(column: $table.soldOnUtc, builder: (column) => column);

  GeneratedColumn<int> get totalCents => $composableBuilder(
    column: $table.totalCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get request =>
      $composableBuilder(column: $table.request, builder: (column) => column);

  GeneratedColumn<String> get problem =>
      $composableBuilder(column: $table.problem, builder: (column) => column);
}

class $$PendingSalesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingSalesTable,
          PendingSaleRow,
          $$PendingSalesTableFilterComposer,
          $$PendingSalesTableOrderingComposer,
          $$PendingSalesTableAnnotationComposer,
          $$PendingSalesTableCreateCompanionBuilder,
          $$PendingSalesTableUpdateCompanionBuilder,
          (
            PendingSaleRow,
            BaseReferences<_$AppDatabase, $PendingSalesTable, PendingSaleRow>,
          ),
          PendingSaleRow,
          PrefetchHooks Function()
        > {
  $$PendingSalesTableTableManager(_$AppDatabase db, $PendingSalesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingSalesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingSalesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingSalesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> saleKey = const Value.absent(),
                Value<String> offlineNumber = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> storeId = const Value.absent(),
                Value<String> soldOnUtc = const Value.absent(),
                Value<int> totalCents = const Value.absent(),
                Value<String> request = const Value.absent(),
                Value<String?> problem = const Value.absent(),
              }) => PendingSalesCompanion(
                id: id,
                saleKey: saleKey,
                offlineNumber: offlineNumber,
                accountId: accountId,
                storeId: storeId,
                soldOnUtc: soldOnUtc,
                totalCents: totalCents,
                request: request,
                problem: problem,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String saleKey,
                required String offlineNumber,
                required String accountId,
                required String storeId,
                required String soldOnUtc,
                required int totalCents,
                required String request,
                Value<String?> problem = const Value.absent(),
              }) => PendingSalesCompanion.insert(
                id: id,
                saleKey: saleKey,
                offlineNumber: offlineNumber,
                accountId: accountId,
                storeId: storeId,
                soldOnUtc: soldOnUtc,
                totalCents: totalCents,
                request: request,
                problem: problem,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PendingSalesTable, PendingSaleRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PendingSalesTable,
                    PendingSaleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingSalesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingSalesTable,
      PendingSaleRow,
      $$PendingSalesTableFilterComposer,
      $$PendingSalesTableOrderingComposer,
      $$PendingSalesTableAnnotationComposer,
      $$PendingSalesTableCreateCompanionBuilder,
      $$PendingSalesTableUpdateCompanionBuilder,
      (
        PendingSaleRow,
        BaseReferences<_$AppDatabase, $PendingSalesTable, PendingSaleRow>,
      ),
      PendingSaleRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$StoredValuesTableTableManager get storedValues =>
      $$StoredValuesTableTableManager(_db, _db.storedValues);
  $$SavedProductsTableTableManager get savedProducts =>
      $$SavedProductsTableTableManager(_db, _db.savedProducts);
  $$PendingSalesTableTableManager get pendingSales =>
      $$PendingSalesTableTableManager(_db, _db.pendingSales);
}
