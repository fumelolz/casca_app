import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/inventory_counts/presentation/providers/inventory_count_list_providers.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_widgets.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_settings_page.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _amountFieldWidth = 160;
final RegExp _amountPattern = RegExp(r'^\d*\.?\d{0,2}');

class InventoryCountSettingsPage extends ConsumerWidget {
  const InventoryCountSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threshold = ref.watch(approvalThresholdProvider);
    final error = threshold.error;

    return CascaSettingsPage(
      title: 'Conteos de inventario',
      subtitle: 'Controla quién puede cerrar un conteo con merma alta.',
      children: [
        CascaSettingsGroup(
          label: 'Aprobación de merma',
          rows: [
            if (threshold.isLoading)
              const Padding(
                padding: EdgeInsets.all(CascaSpacing.space4),
                child: CascaSkeleton(height: CascaSpacing.space8),
              )
            else if (error != null)
              CascaSettingsRow(
                title: apiErrorMessage(
                  error,
                  'No fue posible obtener el umbral.',
                  forbidden: 'No tienes permiso para configurar el umbral.',
                ),
                trailing: CascaButton(
                  label: 'Reintentar',
                  variant: CascaButtonVariant.secondary,
                  onPressed: () => ref.invalidate(approvalThresholdProvider),
                ),
                stackTrailing: true,
              )
            else
              _ThresholdForm(initial: threshold.value),
          ],
        ),
      ],
    );
  }
}

class _ThresholdForm extends ConsumerStatefulWidget {
  const _ThresholdForm({required this.initial});

  final double? initial;

  @override
  ConsumerState<_ThresholdForm> createState() => _ThresholdFormState();
}

class _ThresholdFormState extends ConsumerState<_ThresholdForm> {
  late final _amount = TextEditingController(
    text: widget.initial == null
        ? ''
        : formatQuantity(widget.initial!).replaceAll(',', ''),
  );
  String? _saved;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = double.tryParse(_amount.text);
    setState(() => _saved = null);
    final saved = await ref.read(saveThresholdProvider.notifier).save(value);
    if (!saved || !mounted) return;
    setState(
      () => _saved = value == null
          ? 'Umbral guardado. Ya no se pedirá aprobación.'
          : 'Umbral guardado. Se aplica a los próximos cierres.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(saveThresholdProvider);
    final error = action.error;
    final saved = _saved;

    final notices = [
      if (error != null)
        CountNotice(
          apiErrorMessage(
            error,
            'No fue posible guardar el umbral.',
            forbidden: 'No tienes permiso para configurar el umbral.',
          ),
          tone: CascaChipTone.danger,
        ),
      if (saved != null) CountNotice(saved, tone: CascaChipTone.success),
    ];

    return CascaSettingsRow(
      title: 'Monto máximo sin aprobación (MXN)',
      description:
          'Si la merma de un conteo supera este monto, solo un usuario con '
          'permiso para aprobar conteos podrá completarlo. Déjalo vacío para '
          'no pedir aprobación.',
      footer: notices.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: CascaSpacing.space2,
              children: notices,
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: CascaSpacing.space2,
        children: [
          SizedBox(
            width: _amountFieldWidth,
            child: CascaInput(
              controller: _amount,
              prefixText: r'$',
              hintText: 'Sin umbral',
              enabled: !action.isLoading,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(_amountPattern),
              ],
              onChanged: (_) {
                if (_saved != null) setState(() => _saved = null);
              },
            ),
          ),
          CascaButton(
            label: 'Guardar',
            loading: action.isLoading,
            onPressed: _save,
          ),
        ],
      ),
      stackTrailing: true,
    );
  }
}
