import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/shared/formatters/quantity_input_formatter.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const double _rowMinWidth = 420;

class ProductFieldRow extends StatelessWidget {
  const ProductFieldRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < _rowMinWidth;
        return Flex(
          direction: stacked ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: stacked
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.start,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0)
                const SizedBox.square(dimension: CascaSpacing.space4),
              if (stacked) child else Expanded(child: child),
            ],
          ],
        );
      },
    );
  }
}

class ProductAmountInput extends StatelessWidget {
  const ProductAmountInput({
    super.key,
    required this.controller,
    required this.hintText,
    this.enabled = true,
    this.money = false,
    this.unit,
    this.validator,
  });

  final TextEditingController controller;
  final String hintText;
  final bool enabled;
  final bool money;
  final String? unit;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return CascaInput(
      controller: controller,
      hintText: hintText,
      enabled: enabled,
      prefixText: money ? r'$' : null,
      suffixText: unit,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        money
            ? FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
            : quantityInputFormatter,
      ],
      textInputAction: TextInputAction.next,
      validator: validator,
    );
  }
}
