import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:material_ui/material_ui.dart';

const double _iconMinWidth = 280;

class CustomerSelector extends StatelessWidget {
  const CustomerSelector({
    super.key,
    required this.name,
    required this.emptyLabel,
    required this.onChoose,
    required this.onClear,
    this.label = 'Cliente',
    this.phone,
    this.editable = true,
  });

  final String label;
  final String? name;
  final String? phone;
  final String emptyLabel;
  final VoidCallback? onChoose;
  final VoidCallback onClear;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          _card(context, showIcon: constraints.maxWidth >= _iconMinWidth),
    );
  }

  Widget _card(BuildContext context, {required bool showIcon}) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final selected = name != null;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: CascaSpacing.space3,
        vertical: CascaSpacing.space2,
      ),
      decoration: BoxDecoration(
        borderRadius: CascaRadius.md,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        spacing: CascaSpacing.space3,
        children: [
          if (showIcon)
            CascaIcon(
              CascaIcons.addressBook,
              size: CascaSpacing.space5,
              color: colors.textSecondary,
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textTheme.bodySmall),
                Text(
                  name ?? emptyLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium,
                ),
                if (phone case final phone?)
                  Text(phone, style: textTheme.bodySmall),
              ],
            ),
          ),
          if (editable)
            CascaButton(
              label: selected ? 'Cambiar' : 'Elegir',
              variant: CascaButtonVariant.text,
              size: CascaButtonSize.sm,
              onPressed: onChoose,
            ),
          if (editable && selected)
            CascaButton(
              label: 'Quitar',
              variant: CascaButtonVariant.text,
              size: CascaButtonSize.sm,
              onPressed: onClear,
            ),
        ],
      ),
    );
  }
}
