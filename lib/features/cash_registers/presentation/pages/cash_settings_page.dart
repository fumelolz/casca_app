import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/cash_registers/presentation/providers/cash_settings_providers.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_settings_page.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:casca_app/shared/ui/casca_switch.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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

    return CascaSettingsPage(
      title: 'Corte de caja',
      subtitle: 'Define qué puede ver quien cuenta el efectivo.',
      children: [
        CascaSettingsGroup(
          label: 'Conteo del efectivo',
          rows: [
            if (value != null)
              CascaSettingsRow(
                title: 'Corte ciego',
                description:
                    'Quien cuenta no ve los totales de venta, el efectivo '
                    'esperado ni las diferencias. Solo quien tenga permiso '
                    'para ver importes esperados los consulta.',
                footer: saveError == null
                    ? null
                    : Text(
                        apiErrorMessage(
                          saveError,
                          'No fue posible guardar la configuración.',
                          forbidden:
                              'No tienes permiso para configurar el corte.',
                        ),
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.danger,
                        ),
                      ),
                trailing: CascaSwitch(
                  value: value,
                  semanticLabel: 'Corte ciego',
                  onChanged: busy ? null : toggle,
                ),
                onTap: busy ? null : () => toggle(!value),
              )
            else if (loadError == null || blind.isLoading)
              const Padding(
                padding: EdgeInsets.all(CascaSpacing.space4),
                child: CascaSkeleton(height: CascaSpacing.space8),
              )
            else
              CascaSettingsRow(
                title: apiErrorMessage(
                  loadError,
                  'No fue posible obtener la configuración.',
                  forbidden: 'No tienes permiso para configurar el corte.',
                ),
                trailing: CascaButton(
                  label: 'Reintentar',
                  variant: CascaButtonVariant.secondary,
                  onPressed: () => ref.invalidate(blindCloseProvider),
                ),
                stackTrailing: true,
              ),
          ],
        ),
      ],
    );
  }
}
