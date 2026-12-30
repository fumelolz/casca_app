import 'offline_app.dart';

Map<String, dynamic> _choice(
  String id,
  String name, {
  double extra = 0,
  double? available,
  List<Object?> groups = const [],
}) => {
  'sellableItemId': id,
  'productId': 'p-$id',
  'productVariantId': 'v-$id',
  'name': name,
  'extraPrice': extra,
  'availableQuantity': available,
  'modifierGroups': groups,
};

Map<String, dynamic> wingsComboJson() => {
  ...productJson('combo', 'Combo de alitas', price: 159, stock: 0),
  'affectsInventory': false,
  'combo': {
    'isAvailable': true,
    'parts': [
      {
        'id': 'alitas',
        'name': 'Alitas',
        'quantity': 2,
        'isRequired': true,
        'choices': [
          _choice(
            'orden',
            'Orden de alitas',
            groups: [
              {
                'id': 'sabor',
                'name': 'Sabor',
                'minSelections': 1,
                'maxSelections': 1,
                'allowRepeat': false,
                'modifiers': [
                  {'id': 'bbq', 'name': 'BBQ', 'price': 0},
                  {'id': 'mango', 'name': 'Mango', 'price': 0},
                ],
              },
            ],
          ),
        ],
      },
      {
        'id': 'bebida',
        'name': 'Bebida',
        'quantity': 1,
        'isRequired': true,
        'choices': [
          _choice('coca', 'Coca'),
          _choice('cerveza', 'Cerveza', extra: 15, available: 3),
          _choice('sprite', 'Sprite', available: 0),
        ],
      },
      {
        'id': 'postre',
        'name': 'Postre',
        'quantity': 1,
        'isRequired': false,
        'choices': [_choice('flan', 'Flan', extra: 30)],
      },
    ],
  },
};

Map<String, dynamic> comboSaleJson({
  double returned = 0,
  List<Object?> returns = const [],
}) => {
  'id': 'v1',
  'saleNumber': 'V0000000001',
  'status': 0,
  'canReturn': true,
  'refundableByMethod': [
    {'method': 0, 'amount': 338},
  ],
  'payments': [
    {'method': 0, 'amount': 338, 'cashReceived': 338, 'changeGiven': 0},
  ],
  'subtotal': 338,
  'totalAmount': 338,
  'createdOnUtc': '2026-12-29T16:00:00Z',
  'returns': returns,
  'combos': [
    {
      'id': 'sc1',
      'productId': 'p-combo',
      'name': 'Combo de alitas',
      'price': 159,
      'unitPrice': 159,
      'quantity': 2,
      'total': 318,
      'returnedQuantity': returned,
    },
  ],
  'items': [
    {
      'id': 'suelto',
      'displayName': 'Agua',
      'saleUnitName': 'Pieza',
      'quantity': 1,
      'unitPrice': 20,
      'subtotal': 20,
      'total': 20,
      'returnedQuantity': 0,
    },
    {
      'id': 'i-alitas',
      'saleComboId': 'sc1',
      'comboPartName': 'Alitas',
      'displayName': 'Orden de alitas',
      'saleUnitName': 'Orden',
      'quantity': 4,
      'unitPrice': 60,
      'subtotal': 240,
      'total': 240,
      'returnedQuantity': returned * 2,
      'modifiers': [
        {'name': 'BBQ', 'price': 0, 'quantity': 1},
      ],
    },
    {
      'id': 'i-coca',
      'saleComboId': 'sc1',
      'comboPartName': 'Bebida',
      'displayName': 'Coca',
      'saleUnitName': 'Pieza',
      'quantity': 2,
      'unitPrice': 39,
      'subtotal': 78,
      'total': 78,
      'returnedQuantity': returned,
    },
  ],
};

Map<String, dynamic> comboReturnJson() => {
  'id': 'r1',
  'returnNumber': 'D1',
  'createdOnUtc': '2026-12-29T17:00:00Z',
  'createdByUserName': 'Ana',
  'reason': 'Frío',
  'total': 159,
  'items': [
    {
      'saleItemId': 'i-alitas',
      'displayName': 'Orden de alitas',
      'quantity': 2,
      'refundAmount': 120,
      'restock': false,
    },
    {
      'saleItemId': 'i-coca',
      'displayName': 'Coca',
      'quantity': 1,
      'refundAmount': 39,
      'restock': true,
    },
  ],
  'refunds': [
    {'method': 0, 'amount': 159},
  ],
};
