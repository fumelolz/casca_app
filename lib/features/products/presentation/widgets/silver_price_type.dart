import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_segmented_control.dart';
import 'package:material_ui/material_ui.dart';

class SilverPriceType extends StatelessWidget {
  const SilverPriceType({
    super.key,
    required this.includesSilver,
    required this.onChanged,
  });

  final bool includesSilver;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CascaField(
      label: 'Tipo de precio',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space2,
        children: [
          CascaSegmentedControl<bool>(
            segments: const [
              CascaSegment(value: false, label: 'Precio fijo'),
              CascaSegment(value: true, label: 'Precio base + plata'),
            ],
            value: includesSilver,
            onChanged: onChanged,
          ),
          if (includesSilver)
            Text(
              'Captura los importes sin plata. Al vender se sumará la cotización vigente.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
