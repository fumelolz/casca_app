import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/products/data/models/combo_model.dart';
import 'package:casca_app/features/products/domain/combo_form_rules.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_fields.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_icon_button.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_switch.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const double _extraWidth = 132;

class ComboChoiceFields {
  ComboChoiceFields(this.choice)
    : extraPrice = TextEditingController(
        text: choice.extraPrice == 0
            ? ''
            : formatQuantity(choice.extraPrice).replaceAll(',', ''),
      );

  final ComboChoiceModel choice;
  final TextEditingController extraPrice;

  ComboChoiceModel get value => ComboChoiceModel(
    sellableItemId: choice.sellableItemId,
    name: choice.name,
    isActive: choice.isActive,
    photoPaths: choice.photoPaths,
    extraPrice: parseAmount(extraPrice.text) ?? 0,
  );
}

class ComboPartFields {
  ComboPartFields(ComboPartModel part)
    : id = part.id,
      isRequired = part.isRequired,
      name = TextEditingController(
        text: part.choices.length > 1 ? part.name : '',
      ),
      quantity = TextEditingController(text: '${part.quantity}'),
      choices = [for (final choice in part.choices) ComboChoiceFields(choice)];

  ComboPartFields.product(ComboChoiceModel choice, {int pieces = 1})
    : id = null,
      isRequired = true,
      name = TextEditingController(),
      quantity = TextEditingController(text: '$pieces'),
      choices = [ComboChoiceFields(choice)];

  ComboPartFields.choice(List<ComboChoiceModel> options)
    : id = null,
      isRequired = true,
      name = TextEditingController(),
      quantity = TextEditingController(text: '1'),
      choices = [for (final choice in options) ComboChoiceFields(choice)];

  final String? id;
  final TextEditingController name;
  final TextEditingController quantity;
  final List<ComboChoiceFields> choices;
  bool isRequired;

  bool get isChoice => choices.length > 1;

  ComboPartDraft get value => ComboPartDraft(
    id: id,
    name: name.text,
    quantity: int.tryParse(quantity.text),
    isRequired: isRequired,
    choices: [for (final choice in choices) choice.value],
  );

  bool get hasInvalidPrice => choices.any(
    (choice) => validateOptionalAmount(choice.extraPrice.text) != null,
  );

  void dispose() {
    name.dispose();
    quantity.dispose();
    for (final choice in choices) {
      choice.extraPrice.dispose();
    }
  }
}

Future<void> showComboPartEditor(
  BuildContext context, {
  required ComboPartFields part,
  required VoidCallback onChanged,
  required Future<void> Function() onAddChoice,
}) {
  return showCascaModal<void>(
    context: context,
    builder: (_) => ComboPartEditor(
      part: part,
      onChanged: onChanged,
      onAddChoice: onAddChoice,
    ),
  );
}

class ComboPartEditor extends StatefulWidget {
  const ComboPartEditor({
    super.key,
    required this.part,
    required this.onChanged,
    required this.onAddChoice,
  });

  final ComboPartFields part;
  final VoidCallback onChanged;
  final Future<void> Function() onAddChoice;

  @override
  State<ComboPartEditor> createState() => _ComboPartEditorState();
}

class _ComboPartEditorState extends State<ComboPartEditor> {
  ComboPartFields get _part => widget.part;

  void _changed() {
    setState(() {});
    widget.onChanged();
  }

  Future<void> _addChoice() async {
    await widget.onAddChoice();
    if (mounted) setState(() {});
  }

  void _setOptional(bool optional) {
    _part.isRequired = !optional;
    if (!optional && !_part.isChoice) _part.choices.single.extraPrice.clear();
    _changed();
  }

  void _remove(ComboChoiceFields choice) {
    _part.choices.remove(choice);
    _changed();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => choice.extraPrice.dispose(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isChoice = _part.isChoice;
    final first = _part.choices.first;

    return CascaModal(
      title: isChoice ? 'Lo que elige el cliente' : first.choice.name,
      actions: [
        CascaButton(
          label: 'Listo',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Form(
        onChanged: widget.onChanged,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space4,
          children: [
            if (isChoice)
              CascaField(
                label: 'Qué elige',
                child: CascaInput(
                  controller: _part.name,
                  hintText: 'Por ejemplo: Bebida',
                  maxLength: comboPartNameMaxLength,
                ),
              ),
            CascaField(
              label: isChoice ? 'Cuántos elige' : 'Piezas',
              child: CascaInput(
                controller: _part.quantity,
                hintText: '1',
                maxLength: 2,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
            ),
            if (isChoice) ...[
              Text('Costo adicional', style: textTheme.titleSmall),
              for (final choice in _part.choices) _choice(choice),
              if (_part.choices.length < maxPartChoices)
                Align(
                  alignment: Alignment.centerLeft,
                  child: CascaLink(
                    label: '+ Añadir alternativa',
                    color: context.casca.primary,
                    onTap: _addChoice,
                  ),
                ),
            ],
            Row(
              spacing: CascaSpacing.space3,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Es opcional', style: textTheme.titleSmall),
                      Text(
                        'El cliente puede agregarlo o dejarlo.',
                        style: textTheme.bodySmall?.copyWith(
                          color: context.casca.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                CascaSwitch(
                  value: !_part.isRequired,
                  semanticLabel: 'Es opcional',
                  onChanged: _setOptional,
                ),
              ],
            ),
            if (!isChoice &&
                (!_part.isRequired || first.extraPrice.text.isNotEmpty))
              CascaField(label: 'Costo adicional', child: _extraPrice(first)),
          ],
        ),
      ),
    );
  }

  Widget _extraPrice(ComboChoiceFields choice) {
    return ProductAmountInput(
      key: ObjectKey(choice),
      controller: choice.extraPrice,
      hintText: '0.00',
      money: true,
      validator: validateOptionalAmount,
    );
  }

  Widget _choice(ComboChoiceFields choice) {
    return Row(
      spacing: CascaSpacing.space2,
      children: [
        Expanded(child: Text(choice.choice.name)),
        SizedBox(width: _extraWidth, child: _extraPrice(choice)),
        if (_part.choices.length > 2)
          CascaIconButton(
            icon: CascaIcons.trash,
            label: 'Quitar ${choice.choice.name}',
            onPressed: () => _remove(choice),
          ),
      ],
    );
  }
}
