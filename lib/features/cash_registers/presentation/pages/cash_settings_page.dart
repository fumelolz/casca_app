import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/cash_registers/data/cash_settings_repository.dart';
import 'package:casca_app/features/cash_registers/presentation/providers/cash_settings_providers.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_settings_page.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:casca_app/shared/ui/casca_switch.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _selectWidth = 160;

class CashSettingsPage extends ConsumerWidget {
  const CashSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final settingsState = ref.watch(cashSettingsProvider);
    final saving = ref.watch(saveCashSettingsProvider);
    final settings = settingsState.value;
    final loadError = settingsState.error;
    final saveError = saving.error;
    final busy = saving.isLoading || settingsState.isLoading;
    final controller = ref.read(saveCashSettingsProvider.notifier);

    final saveErrorText = saveError == null
        ? null
        : Text(
            apiErrorMessage(
              saveError,
              'No fue posible guardar la configuración.',
              forbidden: 'No tienes permiso para configurar la caja.',
            ),
            style: textTheme.bodySmall?.copyWith(color: colors.danger),
          );

    if (settings == null) {
      return CascaSettingsPage(
        title: 'Corte de caja',
        subtitle: 'Define qué puede ver quien cuenta el efectivo.',
        children: [
          CascaSettingsGroup(
            label: 'Conteo del efectivo',
            rows: [
              if (loadError == null || settingsState.isLoading)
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
                    onPressed: () => ref.invalidate(cashSettingsProvider),
                  ),
                  stackTrailing: true,
                ),
            ],
          ),
        ],
      );
    }

    void toggle(bool enabled) => controller.saveBlindClose(enabled);

    return CascaSettingsPage(
      title: 'Corte de caja',
      subtitle: 'Define qué puede ver quien cuenta el efectivo.',
      children: [
        CascaSettingsGroup(
          label: 'Conteo del efectivo',
          rows: [
            CascaSettingsRow(
              title: 'Corte ciego',
              description:
                  'Quien cuenta no ve los totales de venta, el efectivo '
                  'esperado ni las diferencias. Solo quien tenga permiso '
                  'para ver importes esperados los consulta.',
              footer: saveErrorText,
              trailing: CascaSwitch(
                value: settings.blindClose,
                semanticLabel: 'Corte ciego',
                onChanged: busy ? null : toggle,
              ),
              onTap: busy ? null : () => toggle(!settings.blindClose),
            ),
          ],
        ),
        CascaSettingsGroup(
          label: 'Devoluciones',
          rows: [
            CascaSettingsRow(
              title: 'Días para aceptar devoluciones',
              description:
                  'Después de este plazo, contado desde la venta, ya no se '
                  'pueden registrar devoluciones.',
              stackTrailing: true,
              trailing: SizedBox(
                width: _selectWidth,
                child: CascaSelect<int>(
                  enabled: !busy,
                  value: settings.returnWindowDays,
                  options: [
                    for (final days in _returnWindowOptions(settings))
                      CascaSelectOption(value: days, label: '$days días'),
                  ],
                  onChanged: (days) {
                    if (days != settings.returnWindowDays) {
                      controller.saveReturnWindowDays(settings, days);
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

List<int> _returnWindowOptions(CashSettings settings) {
  final options = {..._returnWindowDays, settings.returnWindowDays}.toList()
    ..sort();
  return options;
}

const List<int> _returnWindowDays = [7, 15, defaultReturnWindowDays, 60, 90];
