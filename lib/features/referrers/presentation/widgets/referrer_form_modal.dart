import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/features/referrers/presentation/providers/referrer_providers.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_switch.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const int _notesLines = 3;

class ReferrerFormModal extends ConsumerStatefulWidget {
  const ReferrerFormModal({super.key, this.referrer});

  final ReferrerModel? referrer;

  @override
  ConsumerState<ReferrerFormModal> createState() => _ReferrerFormModalState();
}

class _ReferrerFormModalState extends ConsumerState<ReferrerFormModal> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.referrer?.name);
  late final _rate = TextEditingController(
    text: switch (widget.referrer) {
      null => null,
      final referrer => formatQuantity(referrer.ratePercent),
    },
  );
  late final _phone = TextEditingController(text: widget.referrer?.phone);
  late final _notes = TextEditingController(text: widget.referrer?.notes);
  late bool _active = widget.referrer?.active ?? true;
  late bool _showPhone = _phone.text.isNotEmpty;
  late bool _showNotes = _notes.text.isNotEmpty;
  bool _phoneOpened = false;
  bool _notesOpened = false;

  @override
  void dispose() {
    for (final controller in [_name, _rate, _phone, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  void _openPhone() => setState(() {
    _showPhone = true;
    _phoneOpened = true;
  });

  void _openNotes() => setState(() {
    _showNotes = true;
    _notesOpened = true;
  });

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final referrer = widget.referrer;
    final saved = await ref.read(referrerFormControllerProvider.notifier).save({
      'name': _name.text.trim(),
      'ratePercent': parseRate(_rate.text),
      'phone': _optional(_phone),
      'notes': _optional(_notes),
      if (referrer != null) 'active': _active,
    }, referrerId: referrer?.id);
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(referrerFormControllerProvider);
    final editing = widget.referrer != null;

    return CascaModal(
      title: editing ? 'Editar referidor' : 'Nuevo referidor',
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: state.isLoading ? null : () => Navigator.of(context).pop(),
        ),
        CascaButton(
          label: 'Guardar',
          loading: state.isLoading,
          onPressed: _save,
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space3,
          children: [
            CascaField(
              label: 'Nombre',
              child: CascaInput(
                controller: _name,
                hintText: 'Por ejemplo: Juan Pérez',
                maxLength: maxReferrerNameLength,
                textInputAction: TextInputAction.next,
                validator: (text) =>
                    (text ?? '').trim().isEmpty ? 'Escribe el nombre' : null,
              ),
            ),
            CascaField(
              label: 'Porcentaje de comisión',
              child: CascaInput(
                controller: _rate,
                hintText: 'Por ejemplo: 15',
                suffixText: '%',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                validator: (text) => parseRate(text ?? '') == null
                    ? 'Escribe un porcentaje mayor que 0 y hasta 100'
                    : null,
              ),
            ),
            if (_showPhone)
              CascaField(
                key: const ValueKey('phone'),
                label: 'Teléfono',
                child: CascaInput(
                  autofocus: _phoneOpened,
                  controller: _phone,
                  maxLength: maxReferrerPhoneLength,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                ),
              ),
            if (_showNotes)
              CascaField(
                key: const ValueKey('notes'),
                label: 'Notas',
                child: CascaInput(
                  autofocus: _notesOpened,
                  controller: _notes,
                  maxLength: maxReferrerNotesLength,
                  lines: _notesLines,
                ),
              ),
            if (!_showPhone || !_showNotes)
              Wrap(
                children: [
                  if (!_showPhone)
                    CascaLink(
                      label: 'Agregar teléfono',
                      color: colors.textSecondary,
                      onTap: _openPhone,
                    ),
                  if (!_showPhone && !_showNotes)
                    Text(
                      ', ',
                      style: textTheme.labelLarge?.copyWith(
                        color: colors.textSecondary,
                        fontSize: CascaFontSize.sm,
                      ),
                    ),
                  if (!_showNotes)
                    CascaLink(
                      label: _showPhone ? 'Agregar notas' : 'notas',
                      color: colors.textSecondary,
                      onTap: _openNotes,
                    ),
                ],
              ),
            if (editing) ...[
              Row(
                spacing: CascaSpacing.space3,
                children: [
                  Expanded(child: Text('Activo', style: textTheme.bodyMedium)),
                  CascaSwitch(
                    value: _active,
                    semanticLabel: 'Activo',
                    onChanged: state.isLoading
                        ? null
                        : (active) => setState(() => _active = active),
                  ),
                ],
              ),
              Text(
                'Los cambios solo aplican a ventas nuevas. Si lo desactivas, conserva lo que tenga pendiente.',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
            if (state.error case final error?)
              Text(
                apiErrorMessage(
                  error,
                  'No fue posible guardar al referidor.',
                  forbidden: 'No tienes permiso para administrar referidores.',
                ),
                style: textTheme.bodyMedium?.copyWith(color: colors.danger),
              ),
          ],
        ),
      ),
    );
  }
}
