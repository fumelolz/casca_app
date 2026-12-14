import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/printing/label_printer_settings.dart';
import 'package:casca_app/core/printing/product_label.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _sizeFieldWidth = 240;
const String _customSize = 'personalizado';

const List<LabelSize> _commonSizes = [
  LabelSize(),
  LabelSize(widthMm: 50, heightMm: 25),
  LabelSize(widthMm: 40, heightMm: 30),
  LabelSize(widthMm: 50, heightMm: 30),
  LabelSize(widthMm: 58, heightMm: 40),
  LabelSize(widthMm: 100, heightMm: 50),
  LabelSize(widthMm: 100, heightMm: 150),
];

String _sizeKey(LabelSize size) => '${size.widthMm}x${size.heightMm}';

String _sizeLabel(LabelSize size) => '${size.widthMm} × ${size.heightMm} mm';

class LabelSizeRow extends ConsumerWidget {
  const LabelSizeRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = ref.watch(labelPrinterSettingsProvider.select((s) => s.size));
    final custom = !_commonSizes.any(
      (preset) => _sizeKey(preset) == _sizeKey(size),
    );

    Future<void> editCustom() async {
      final chosen = await showCascaModal<LabelSize>(
        context: context,
        size: CascaModalSize.sm,
        builder: (_) => _CustomSizeModal(initial: size),
      );
      if (chosen == null) return;
      ref.read(labelPrinterSettingsProvider.notifier).resize(chosen);
    }

    void select(String key) {
      if (key == _customSize) {
        editCustom();
        return;
      }
      ref
          .read(labelPrinterSettingsProvider.notifier)
          .resize(_commonSizes.firstWhere((preset) => _sizeKey(preset) == key));
    }

    return CascaSettingsRow(
      title: 'Tamaño de la etiqueta',
      description: 'Medida de cada etiqueta del rollo.',
      footer: custom
          ? CascaLink(
              label: 'Editar medida',
              onTap: editCustom,
              fontSize: CascaFontSize.xs,
            )
          : null,
      trailing: SizedBox(
        width: _sizeFieldWidth,
        child: CascaSelect<String>(
          options: [
            for (final preset in _commonSizes)
              CascaSelectOption(
                value: _sizeKey(preset),
                label: _sizeLabel(preset),
              ),
            CascaSelectOption(
              value: _customSize,
              label: custom
                  ? 'Personalizado (${_sizeLabel(size)})'
                  : 'Personalizado…',
            ),
          ],
          value: custom ? _customSize : _sizeKey(size),
          onChanged: select,
        ),
      ),
      stackTrailing: true,
    );
  }
}

class _CustomSizeModal extends StatefulWidget {
  const _CustomSizeModal({required this.initial});

  final LabelSize initial;

  @override
  State<_CustomSizeModal> createState() => _CustomSizeModalState();
}

class _CustomSizeModalState extends State<_CustomSizeModal> {
  final _form = GlobalKey<FormState>();
  late final _width = TextEditingController(text: '${widget.initial.widthMm}');
  late final _height = TextEditingController(
    text: '${widget.initial.heightMm}',
  );

  @override
  void dispose() {
    _width.dispose();
    _height.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop(
      LabelSize(
        widthMm: int.parse(_width.text),
        heightMm: int.parse(_height.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CascaModal(
      title: 'Medida personalizada',
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        CascaButton(label: 'Guardar', onPressed: _save),
      ],
      child: Form(
        key: _form,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CascaSpacing.space3,
          children: [
            Expanded(
              child: CascaField(
                label: 'Ancho',
                child: _MillimetersInput(
                  controller: _width,
                  isValid: LabelSize.isValidWidth,
                  range: '${LabelSize.minWidthMm} a ${LabelSize.maxWidthMm} mm',
                  onSubmitted: _save,
                ),
              ),
            ),
            Expanded(
              child: CascaField(
                label: 'Alto',
                child: _MillimetersInput(
                  controller: _height,
                  isValid: LabelSize.isValidHeight,
                  range:
                      '${LabelSize.minHeightMm} a ${LabelSize.maxHeightMm} mm',
                  onSubmitted: _save,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MillimetersInput extends StatelessWidget {
  const _MillimetersInput({
    required this.controller,
    required this.isValid,
    required this.range,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final bool Function(int? value) isValid;
  final String range;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return CascaInput(
      controller: controller,
      suffixText: 'mm',
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      maxLength: 3,
      validator: (text) => isValid(int.tryParse(text ?? '')) ? null : range,
      onFieldSubmitted: (_) => onSubmitted(),
    );
  }
}
