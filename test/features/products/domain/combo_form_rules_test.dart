import 'package:casca_app/features/products/data/models/combo_model.dart';
import 'package:casca_app/features/products/domain/combo_form_rules.dart';
import 'package:flutter_test/flutter_test.dart';

const _wings = ComboChoiceModel(sellableItemId: 'a', name: 'Alitas');
const _beer = ComboChoiceModel(
  sellableItemId: 'c',
  name: 'Cerveza',
  extraPrice: 15,
);
const _fixed = ComboPartDraft(id: 'x', choices: [_wings]);
const _drink = ComboPartDraft(name: ' Bebida ', choices: [_wings, _beer]);

ComboDraft _draft({
  String name = 'Combo',
  String? category = 'c1',
  double? price = 159,
  List<ComboPartDraft> parts = const [_fixed, _drink],
}) => ComboDraft(name: name, categoryId: category, price: price, parts: parts);

void main() {
  test('explica lo primero que falta', () {
    expect(comboProblem(_draft()), isNull);
    expect(comboProblem(_draft(name: ' ')), 'Escribe el nombre del combo.');
    expect(comboProblem(_draft(category: null)), 'Elige una categoría.');
    expect(comboProblem(_draft(price: 0)), 'Escribe el precio del combo.');
    expect(
      comboProblem(_draft(parts: const [])),
      'Agrega los productos del combo.',
    );
    expect(
      comboProblem(
        _draft(
          parts: const [
            _fixed,
            ComboPartDraft(choices: [_wings, _beer]),
          ],
        ),
      ),
      'Ponle nombre a lo que elige el cliente, como «Bebida».',
    );
    expect(
      comboProblem(_draft(parts: const [_drink, _drink])),
      'Usa un nombre distinto para cada cosa que elige el cliente.',
    );
    expect(
      comboProblem(
        _draft(
          parts: const [
            _fixed,
            ComboPartDraft(quantity: null, choices: [_beer]),
          ],
        ),
      ),
      'Las piezas de Cerveza deben ser de 1 a 99.',
    );
    expect(
      comboProblem(
        _draft(
          parts: const [
            _fixed,
            ComboPartDraft(isRequired: false, choices: [_beer]),
          ],
        ),
      ),
      'Agrega al menos 2 productos que no sean opcionales.',
    );
  });

  test('un producto repetido no repite el nombre', () {
    final request = comboRequest(
      _draft(
        parts: const [
          _fixed,
          ComboPartDraft(isRequired: false, choices: [_wings]),
        ],
      ),
    );
    expect(
      [for (final part in request['parts']! as List) (part as Map)['name']],
      ['Alitas', 'Alitas 2'],
    );
  });

  test('conserva la parte existente y limpia los textos', () {
    final request = comboRequest(_draft(), version: 4);
    expect(request['version'], 4);
    expect(request['barcode'], isNull);
    final parts = request['parts']! as List;
    expect((parts.first as Map)['id'], 'x');
    expect(parts.last, {
      'name': 'Bebida',
      'quantity': 1,
      'isRequired': true,
      'choices': [
        {'sellableItemId': 'a', 'extraPrice': 0.0},
        {'sellableItemId': 'c', 'extraPrice': 15.0},
      ],
    });
    expect(comboRequest(_draft()).containsKey('version'), isFalse);
  });

  test('compara contra el precio por separado aunque falte el precio', () {
    expect(comboPreviewRequest(159, const []), isNull);
    expect(
      comboPreviewRequest(null, const [_fixed, _drink]),
      containsPair('price', 0),
    );
    final request = comboPreviewRequest(159, const [_fixed, _drink])!;
    expect(request['parts'], hasLength(2));
  });

  test('avisa si no ahorra, si pierde o si falta un costo', () {
    const preview = ComboPreviewModel(
      separatePriceMin: 100,
      separatePriceMax: 120,
      savingsMin: -59,
      savingsMax: 0,
      profitMin: -10,
      profitMax: 5,
      productsWithoutCost: ['Coca'],
    );
    expect(comboPreviewWarnings(preview, 159), hasLength(2));
    expect(comboPreviewWarnings(preview, null), isEmpty);
    expect(comboSummaryRows(preview, 159), [
      (
        label: 'El combo cuesta de más',
        value: r'$0 – $59',
        tone: ComboSummaryTone.danger,
      ),
      (
        label: 'Ganancia bruta estimada',
        value: 'No disponible',
        tone: ComboSummaryTone.muted,
      ),
    ]);
    expect(
      comboSummaryRows(preview, null).map((row) => row.value),
      everyElement('—'),
    );
    expect(missingCostsLabel(1), 'Falta el costo de 1 producto.');
    expect(moneyRange(100, 100), r'$100');
    expect(moneyRange(100, 120), r'$100 – $120');
  });
}
