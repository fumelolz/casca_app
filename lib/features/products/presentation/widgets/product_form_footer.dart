import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/layout/sidebar_controller.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:material_ui/material_ui.dart';

const double productFormMaxWidth = 720;

class ProductFormFooter extends StatelessWidget {
  const ProductFormFooter({
    super.key,
    required this.messages,
    required this.cancelLabel,
    required this.saveLabel,
    required this.saving,
    required this.onCancel,
    required this.onSave,
    this.maxWidth = productFormMaxWidth,
  });

  final List<String> messages;
  final String cancelLabel;
  final String saveLabel;
  final bool saving;
  final VoidCallback onCancel;
  final VoidCallback onSave;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final stacked = MediaQuery.sizeOf(context).width <= mobileBreakpoint;
    final cancel = CascaButton(
      label: cancelLabel,
      variant: CascaButtonVariant.secondary,
      fullWidth: stacked,
      onPressed: saving ? null : onCancel,
    );
    final save = CascaButton(
      label: saveLabel,
      loading: saving,
      fullWidth: stacked,
      onPressed: onSave,
    );

    final horizontal = stacked ? CascaSpacing.space4 : CascaSpacing.space7;

    return Container(
      key: const Key('product-form-footer'),
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        horizontal,
        CascaSpacing.space3,
        horizontal,
        CascaSpacing.space3 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final message in messages)
                Padding(
                  padding: const EdgeInsets.only(bottom: CascaSpacing.space2),
                  child: Text(
                    message,
                    textAlign: TextAlign.end,
                    style: textTheme.bodyMedium?.copyWith(color: colors.danger),
                  ),
                ),
              if (stacked) ...[
                save,
                const SizedBox(height: CascaSpacing.space2),
                cancel,
              ] else
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    cancel,
                    const SizedBox(width: CascaSpacing.space3),
                    save,
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
