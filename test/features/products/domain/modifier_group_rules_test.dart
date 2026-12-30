import 'package:casca_app/features/products/data/models/modifier_group_model.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:flutter_test/flutter_test.dart';

ModifierGroupDraft _draft({
  String name = 'Salsas',
  String internalName = '',
  bool repeat = false,
  int min = 0,
  int? max,
  List<ModifierDraft> modifiers = const [
    ModifierDraft(id: 'm1', name: 'Catsup'),
    ModifierDraft(name: 'Queso', price: 15, isActive: false),
  ],
}) => ModifierGroupDraft(
  name: name,
  internalName: internalName,
  allowRepeat: repeat,
  minSelections: min,
  maxSelections: max,
  modifiers: modifiers,
);

void main() {
  test('explica qué falta en el grupo', () {
    expect(modifierGroupProblem(_draft()), isNull);
    expect(
      modifierGroupProblem(_draft(name: ' ')),
      'Escribe el nombre del grupo.',
    );
    expect(
      modifierGroupProblem(_draft(modifiers: const [])),
      'Agrega al menos una opción.',
    );
    expect(
      modifierGroupProblem(_draft(min: 2)),
      'Necesitas al menos 2 opciones activas.',
    );
    expect(
      modifierGroupProblem(_draft(min: 2, max: 1)),
      'El máximo no puede ser menor que el mínimo.',
    );
    expect(
      modifierGroupProblem(
        _draft(
          modifiers: const [
            ModifierDraft(name: 'Catsup'),
            ModifierDraft(name: 'catsup '),
          ],
        ),
      ),
      'Hay opciones con el mismo nombre.',
    );
  });

  test('si se puede repetir basta una opción activa', () {
    expect(modifierGroupProblem(_draft(min: 2, repeat: true)), isNull);
    expect(
      toModifierGroupRequest(
        _draft(repeat: true),
        isEdit: false,
      )['allowRepeat'],
      isTrue,
    );
  });

  test('distingue los grupos por su nombre interno', () {
    const others = [ModifierGroupModel(id: 'g', name: 'Salsas', modifiers: [])];
    expect(repeatedInternalName(_draft(name: ' salsas'), others), 'Salsas');
    expect(
      repeatedInternalName(_draft(internalName: 'Salsas alitas'), others),
      isNull,
    );
    final request = toModifierGroupRequest(
      _draft(internalName: ' Salsas alitas '),
      isEdit: false,
    );
    expect(request['internalName'], 'Salsas alitas');
    expect(
      toModifierGroupRequest(_draft(), isEdit: false)['internalName'],
      isNull,
    );
  });

  test('al editar conserva el id y el estado de cada opción', () {
    final edit = toModifierGroupRequest(_draft(), isEdit: true);
    expect(edit['isActive'], isTrue);
    expect(edit['modifiers'], [
      {'id': 'm1', 'name': 'Catsup', 'price': 0.0, 'isActive': true},
      {'name': 'Queso', 'price': 15.0, 'isActive': false},
    ]);
    final create = toModifierGroupRequest(_draft(), isEdit: false);
    expect(create, isNot(contains('isActive')));
  });
}
