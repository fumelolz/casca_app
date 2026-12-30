import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/combo_rules.dart';
import 'package:casca_app/features/pos/domain/offline_sale_rules.dart';
import 'package:casca_app/features/pos/domain/sale_error_rules.dart';
import 'package:casca_app/features/pos/domain/sale_request.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/offline_app.dart';
import '../../../support/combo_json.dart';

void main() {
  final item = PosCatalogItemModel.fromJson(wingsComboJson());
  final combo = item.combo!;
  final wings = combo.parts[0];
  final drink = combo.parts[1];
  final dessert = combo.parts[2];

  List<ComboPiece> complete({String drinkId = 'coca'}) {
    var pieces = initialPieces(combo);
    pieces = [
      for (final piece in pieces) piece.copyWith(modifiers: {'bbq': 1}),
    ];
    final choice = drink.choices.firstWhere((c) => c.sellableItemId == drinkId);
    return addPiece(drink, choice, pieces);
  }

  CartLine line({double quantity = 1, String drinkId = 'coca'}) => CartLine(
    item: item,
    quantity: quantity,
    combo: comboSelections(combo, complete(drinkId: drinkId)),
  );

  test('lo fijo ya viene elegido y avisa lo que falta en orden', () {
    final pieces = initialPieces(combo);
    expect(pieces, hasLength(2));
    expect(missingChoice(combo, pieces)?.message, contains('Sabor'));

    final flavored = [
      for (final piece in pieces) piece.copyWith(modifiers: {'bbq': 1}),
    ];
    expect(
      missingChoice(combo, flavored)?.message,
      'Elige una opción de Bebida',
    );
    expect(missingChoice(combo, complete()), isNull);
    expect(partTitle(drink), 'Bebida · Elige 1');
    expect(partTitle(dessert), endsWith('Opcional'));
    expect(fixedPartName(wings), '2 × ${wings.choices.single.name}');
    expect(chosenSummary(dessert, pieces), (summary: '', extra: 0.0));
    expect(
      chosenSummary(
        dessert,
        togglePiece(dessert, dessert.choices.single, pieces),
      ),
      (
        summary: dessert.choices.single.name,
        extra: dessert.choices.single.extraPrice,
      ),
    );
  });

  test(
    'cambia la bebida, no deja la obligatoria vacía y quita lo opcional',
    () {
      var pieces = togglePiece(drink, drink.choices[1], complete());
      expect(
        piecesOf(pieces, drink.id).single.choice.sellableItemId,
        'cerveza',
      );
      pieces = togglePiece(drink, drink.choices[1], pieces);
      expect(piecesOf(pieces, drink.id), hasLength(1));

      pieces = togglePiece(dessert, dessert.choices.single, pieces);
      expect(piecesOf(pieces, dessert.id), hasLength(1));
      pieces = togglePiece(dessert, dessert.choices.single, pieces);
      expect(piecesOf(pieces, dessert.id), isEmpty);
    },
  );

  test('la nota es una sola y va con el primer producto', () {
    final selections = comboSelections(combo, complete(), ' Sin cebolla ');
    expect(
      [for (final selection in selections) selection.options.note],
      ['Sin cebolla', 'Sin cebolla', null],
    );
    expect(selectionPieces(selections), hasLength(2));
    expect(comboNote(selections), 'Sin cebolla');
    expect(comboNote(comboSelections(combo, complete())), isEmpty);
  });

  test('no agrega lo agotado', () {
    final soldOut = drink.choices[2];
    expect(soldOut.isSoldOut, isTrue);
    expect(canAddPiece(drink, soldOut, initialPieces(combo)), isFalse);
  });

  test('suma los costos adicionales y respeta las existencias', () {
    final beer = line(drinkId: 'cerveza');
    expect(beer.unitPrice, 174);
    expect(line().unitPrice, 159);
    expect(maxLineQuantity([beer], beer), 3);
    expect(maxLineQuantity([line()], line()), maxCombos);
    expect(beer.key, isNot(line().key));
  });

  test('manda los combos aparte de los productos sueltos', () {
    final water = CartLine(
      item: PosCatalogItemModel.fromJson(productJson('agua', 'Agua')),
      quantity: 1,
    );
    final request = previewRequest([line(quantity: 2), water], null);

    expect(request['items'], hasLength(1));
    final sent = (request['combos'] as List).single as Map;
    expect(sent['productId'], 'p-combo');
    expect(sent['quantity'], 2);
    expect(sent['selections'], [
      for (var i = 0; i < 2; i++)
        {
          'comboPartId': 'alitas',
          'sellableItemId': 'orden',
          'modifierIds': ['bbq'],
        },
      {'comboPartId': 'bebida', 'sellableItemId': 'coca'},
    ]);
  });

  test('el error de un combo se muestra en su renglón', () {
    final water = CartLine(
      item: PosCatalogItemModel.fromJson(productJson('agua', 'Agua')),
      quantity: 1,
    );
    final failure = saleFailure(
      const ApiException(
        type: ApiErrorType.client,
        statusCode: 409,
        details: [
          ApiErrorDetail(
            code: 'X',
            field: 'combos[0]',
            description: 'Ya no hay suficiente Cerveza.',
          ),
        ],
      ),
      [water, line()],
    );
    expect(failure.lineErrors, {line().key: 'Ya no hay suficiente Cerveza.'});
  });

  test('sin internet no se cobran combos', () {
    expect(
      offlineSaleBlock(
        [line()],
        priceListId: null,
        hasCustomer: false,
        timeLeft: const Duration(hours: 1),
      ),
      offlineComboMessage,
    );
  });
}
