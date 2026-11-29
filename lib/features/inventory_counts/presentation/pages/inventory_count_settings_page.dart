import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/features/inventory_counts/presentation/providers/inventory_count_list_providers.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_widgets.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _formMaxWidth = 560;
final RegExp _amountPattern = RegExp(r'^\d*\.?\d{0,2}');

class InventoryCountSettingsPage extends ConsumerWidget {
  const InventoryCountSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threshold = ref.watch(approvalThresholdProvider);
    final error = threshold.error;

    return SingleChildScrollView(
      padding: pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space5,
        children: [
          const CascaPageHeader(
            title: 'Conteos de inventario',
            subtitle: 'Controla quién puede cerrar un conteo con merma alta.',
          ),
          Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _formMaxWidth),
              child: CascaCard(
                title: 'Aprobación de merma',
                child: threshold.isLoading
                    ? const CascaSkeleton(height: CascaSpacing.space8)
                    : error != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: CascaSpacing.space3,
                        children: [
                          Text(
                            apiErrorMessage(
                              error,
                              'No fue posible obtener el umbral.',
                              forbidden:
                                  'No tienes permiso para configurar el '
                                  'umbral.',
                            ),
                          ),
                          CascaButton(
                            label: 'Reintentar',
                            variant: CascaButtonVariant.secondary,
                            onPressed: () =>
                                ref.invalidate(approvalThresholdProvider),
                          ),
                        ],
                      )
                    : _ThresholdForm(initial: threshold.value),
              ),
            ),
          ),
        ],
      ),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space4,
      children: [
        Text(
          'Si la merma de un conteo supera este monto, solo un usuario con '
          'permiso para aprobar conteos podrá completarlo.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        CountField(
          label: 'Monto máximo de merma sin aprobación (MXN)',
          hint: 'Déjalo vacío para no pedir aprobación.',
          child: CascaInput(
            controller: _amount,
            prefixText: r'$',
            hintText: 'Sin umbral',
            enabled: !action.isLoading,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(_amountPattern),
            ],
            onChanged: (_) {
              if (_saved != null) setState(() => _saved = null);
            },
          ),
        ),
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
        Align(
          alignment: Alignment.centerRight,
          child: CascaButton(
            label: 'Guardar',
            loading: action.isLoading,
            onPressed: _save,
          ),
        ),
      ],
    );
  }
}
