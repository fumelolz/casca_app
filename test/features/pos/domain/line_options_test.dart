import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/line_options.dart';
import 'package:casca_app/features/pos/domain/offline_sale_rules.dart';
import 'package:casca_app/features/pos/domain/sale_request.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, int> _one(Set<String> ids) => {for (final id in ids) id: 1};

PosModifierGroupModel _group({int min = 0, int? max, bool repeat = false}) =>
    PosModifierGroupModel(
      id: 'g',
      name: 'Término',
      minSelections: min,
      maxSelections: max,
      allowRepeat: repeat,
      modifiers: const [
        PosModifierModel(id: 'a', name: 'Medio'),
        PosModifierModel(id: 'b', name: 'Queso', price: 15),
        PosModifierModel(id: 'c', name: 'Tocino', price: 20.5),
      ],
    );

PosCatalogItemModel _burger({PosModifierGroupModel? group}) =>
    PosCatalogItemModel(
      id: 'i',
      productId: 'p',
      sellableItemId: 'u',
      displayName: 'Hamburguesa',
      price: 80,
      sku: '',
      quantity: 0,
      conversionFactor: 1,
      allowsDecimalQuantity: false,
      affectsInventory: false,
      modifierGroups: [?group],
    );

CartLine _line(Set<String> ids, {String? note, double quantity = 1}) {
  final group = _group();
  return CartLine(
    item: _burger(group: group),
    quantity: quantity,
    options: LineOptions(
      modifiers: selectedModifiers([group], _one(ids)),
      note: note,
    ),
  );
}

String? _block(CartLine line) => offlineSaleBlock(
  [line],
  priceListId: null,
  hasCustomer: false,
  timeLeft: const Duration(hours: 1),
);

void main() {
  test('van en línea hasta cuatro opciones que quepan y no se repitan', () {
    PosModifierGroupModel group(List<String> names, {bool repeat = false}) =>
        PosModifierGroupModel(
          id: 'g',
          name: 'Sabor',
          minSelections: 1,
          maxSelections: repeat ? 3 : 1,
          allowRepeat: repeat,
          modifiers: [
            for (final name in names) PosModifierModel(id: name, name: name),
          ],
        );

    expect(fitsInline(group(['Jamaica', 'Horchata', 'Limón'])), isTrue);
    expect(fitsInline(group(['Uva', 'Kiwi', 'Piña', 'Coco'])), isTrue);
    expect(fitsInline(group(['Uva', 'Kiwi', 'Piña', 'Coco', 'Té'])), isFalse);
    expect(
      fitsInline(group(['Mango habanero', 'Lemon pepper', 'Parmesano'])),
      isFalse,
    );
    expect(fitsInline(group(['Uva', 'Kiwi'], repeat: true)), isFalse);
  });

  test('la etiqueta dice cuántas se eligen', () {
    expect(groupTitle(_group()), endsWith(' · Opcional'));
    expect(groupTitle(_group(max: 2)), endsWith(' · Opcional, hasta 2'));
    expect(groupTitle(_group(min: 1, max: 1)), endsWith(' · Elige 1'));
    expect(groupTitle(_group(min: 1)), endsWith(' · Elige al menos 1'));
  });

  test('con máximo uno cambia la elección y no la deja vacía', () {
    final group = _group(min: 1, max: 1);
    expect(toggleModifier(group, _one({'a'}), 'b'), _one({'b'}));
    expect(toggleModifier(group, _one({'b'}), 'b'), _one({'b'}));
    expect(toggleModifier(_group(max: 1), _one({'b'}), 'b'), isEmpty);
  });

  test('al llegar al máximo no deja agregar otra', () {
    final group = _group(max: 2);
    expect(canToggleModifier(group, _one({'a', 'b'}), 'c'), isFalse);
    expect(toggleModifier(group, _one({'a', 'b'}), 'c'), _one({'a', 'b'}));
    expect(toggleModifier(group, _one({'a', 'b'}), 'a'), _one({'b'}));
  });

  test('si se puede repetir, cada una cuenta y se cobra', () {
    final wings = _group(min: 2, max: 2, repeat: true);
    expect(canRepeat(wings), isTrue);
    expect(canRepeat(_group(max: 1, repeat: true)), isFalse);

    final one = setModifierQuantity(wings, const {}, 'b', 1);
    expect(missingGroup([wings], one), wings);
    final two = setModifierQuantity(wings, one, 'b', 5);
    expect(two, {'b': 2});
    expect(canAddModifier(wings, two), isFalse);
    expect(setModifierQuantity(wings, two, 'a', 1), two);
    expect(setModifierQuantity(wings, two, 'b', 0), isEmpty);

    final options = LineOptions(modifiers: selectedModifiers([wings], two));
    expect(options.total, 30);
    expect(options.modifierIds, ['b', 'b']);
    expect(options.modifiers.single.label, '2 x Queso');
    expect(
      options.key,
      isNot(LineOptions(modifiers: selectedModifiers([wings], one)).key),
    );
  });

  test('avisa del grupo obligatorio que falta', () {
    final group = _group(min: 1);
    expect(missingGroup([group], {}), group);
    expect(missingGroup([group], _one({'a'})), isNull);
    expect(missingGroupMessage(group), 'Elige una opción de Término');
  });

  test('suma los extras por cantidad', () {
    final line = _line({'b', 'c'}, quantity: 2);
    expect(line.unitPrice, 115.5);
    expect(untaxedPreview([line]).finalTotal, 231);
  });

  test('las opciones y la nota separan renglones', () {
    expect(_line({'b'}).key, isNot(_line({'c'}).key));
    expect(_line({'b'}).key, isNot(_line({'b'}, note: 'Sin sal').key));
    expect(_line({'b', 'c'}).key, _line({'c', 'b'}).key);
  });

  test('al cambiar opciones se junta con el renglón igual', () {
    final plain = _line({}, quantity: 2);
    final cheese = _line({'b'});
    final lines = replaceLine(
      [plain, cheese],
      cheese,
      cheese.withOptions(const LineOptions()),
    );
    expect(lines.single.quantity, 3);
  });

  test('la venta envía opciones y nota', () {
    final item =
        (previewRequest([
                      _line({'b'}, note: 'Sin sal'),
                    ], null)['items']
                    as List)
                .single
            as Map;
    expect(item['modifierIds'], ['b']);
    expect(item['note'], 'Sin sal');
    final plain = (previewRequest([_line({})], null)['items'] as List).single;
    expect(plain, isNot(contains('modifierIds')));
    expect(plain, isNot(contains('note')));
  });

  test('sin internet no cobra opciones, notas ni grupos obligatorios', () {
    expect(_block(_line({})), isNull);
    expect(_block(_line({'b'})), offlineOptionsMessage);
    expect(_block(_line({}, note: 'Sin sal')), offlineOptionsMessage);
    expect(
      _block(CartLine(item: _burger(group: _group(min: 1)), quantity: 1)),
      offlineRequiredOptionsInCartMessage,
    );
  });
}
