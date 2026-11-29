import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/features/cash_registers/presentation/providers/cash_settings_providers.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_checkbox.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _formMaxWidth = 560;

class CashSettingsPage extends ConsumerWidget {
  const CashSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final blind = ref.watch(blindCloseProvider);
    final saving = ref.watch(saveBlindCloseProvider);
    final value = blind.value;
    final loadError = blind.error;
    final saveError = saving.error;
    final busy = saving.isLoading || blind.isLoading;
    void toggle(bool enabled) =>
        ref.read(saveBlindCloseProvider.notifier).save(enabled);

    return SingleChildScrollView(
      padding: pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space5,
        children: [
          const CascaPageHeader(
            title: 'Corte de caja',
            subtitle: 'Define qué puede ver quien cuenta el efectivo.',
          ),
          Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _formMaxWidth),
              child: CascaCard(
                child: value == null
                    ? loadError == null || blind.isLoading
                          ? const CascaSkeleton(height: CascaSpacing.space8)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: CascaSpacing.space3,
                              children: [
                                Text(
                                  apiErrorMessage(
                                    loadError,
                                    'No fue posible obtener la configuración.',
                                    forbidden: 'No tienes permiso para configurar el corte.',
                                  ),
                                ),
                                CascaButton(
                                  label: 'Reintentar',
                                  variant: CascaButtonVariant.secondary,
                                  onPressed: () =>
                                      ref.invalidate(blindCloseProvider),
                                ),
                              ],
                            )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: CascaSpacing.space3,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CascaCheckbox(
                                value: value,
                                semanticLabel: 'Corte ciego',
                                onChanged: busy ? null : toggle,
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    top: CascaSpacing.space3,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: CascaSpacing.space1,
                                    children: [
                                      Text(
                                        'Corte ciego',
                                        style: textTheme.titleSmall,
                                      ),
                                      Text(
                                        'Quien cuenta no ve los totales de '
                                        'venta, el efectivo esperado ni las '
                                        'diferencias. Solo quien tenga permiso '
                                        'para ver importes esperados los '
                                        'consulta.',
                                        style: textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (saveError != null)
                            Text(
                              apiErrorMessage(
                                saveError,
                                'No fue posible guardar la configuración.',
                                forbidden: 'No tienes permiso para configurar el corte.',
                              ),
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.danger,
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
