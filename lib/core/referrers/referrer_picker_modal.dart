import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_providers.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ReferrerPickerModal extends ConsumerStatefulWidget {
  const ReferrerPickerModal({super.key});

  @override
  ConsumerState<ReferrerPickerModal> createState() =>
      _ReferrerPickerModalState();
}

class _ReferrerPickerModalState extends ConsumerState<ReferrerPickerModal> {
  String _term = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final search = activeReferrerSearchProvider(_term);
    final results = ref.watch(search);
    final referrers = results.value;

    return CascaModal(
      title: 'Agregar referidor',
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space3,
        children: [
          CascaInput(
            hintText: 'Buscar por nombre...',
            iconStart: CascaIcons.magnifyingGlass,
            clearable: true,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (typed) => setState(() => _term = typed.trim()),
          ),
          if (results.error case final error? when !results.isLoading) ...[
            Text(
              apiErrorMessage(
                error,
                'No fue posible buscar referidores.',
                forbidden: 'No tienes permiso para elegir un referidor.',
              ),
              style: textTheme.bodyMedium?.copyWith(color: colors.danger),
            ),
            CascaButton(
              label: 'Reintentar',
              variant: CascaButtonVariant.secondary,
              onPressed: () => ref.invalidate(search),
            ),
          ] else if (referrers == null || results.isLoading)
            const CascaSkeleton(height: CascaSpacing.space8)
          else if (referrers.isEmpty)
            Text(
              'No se encontraron referidores activos.',
              style: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
            )
          else
            for (final referrer in referrers) _option(context, referrer),
        ],
      ),
    );
  }

  Widget _option(BuildContext context, ReferrerModel referrer) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: CascaRadius.md,
        onTap: () => Navigator.of(context).pop(referrer),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: CascaSpacing.space3),
          child: Row(
            spacing: CascaSpacing.space3,
            children: [
              Expanded(child: Text(referrer.name, style: textTheme.bodyMedium)),
              Text(
                formatRate(referrer.ratePercent),
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
