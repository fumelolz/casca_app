import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/customers/customer_model.dart';
import 'package:casca_app/core/customers/customer_picker_modal.dart';
import 'package:casca_app/core/customers/customer_rules.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:casca_app/features/quotes/domain/quote_rules.dart';
import 'package:casca_app/features/quotes/presentation/providers/quote_editor_provider.dart';
import 'package:casca_app/features/quotes/presentation/widgets/quote_common.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_segmented_control.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const int _maxNotesLength = 500;
const int _notesLines = 3;
const int _keepValidity = 0;

class QuoteSummaryCard extends ConsumerStatefulWidget {
  const QuoteSummaryCard({
    super.key,
    required this.target,
    required this.onSave,
  });

  final QuoteEditorTarget target;
  final VoidCallback onSave;

  @override
  ConsumerState<QuoteSummaryCard> createState() => _QuoteSummaryCardState();
}

class _QuoteSummaryCardState extends ConsumerState<QuoteSummaryCard> {
  late final _notes = TextEditingController(
    text: ref.read(quoteEditorProvider(widget.target)).notes,
  );

  QuoteEditorController get _controller =>
      ref.read(quoteEditorProvider(widget.target).notifier);

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _chooseCustomer() async {
    final controller = _controller;
    final customer = await showCascaModal<CustomerModel>(
      context: context,
      builder: (_) => const CustomerPickerModal(),
    );
    if (customer == null || !mounted) return;
    controller.setCustomer(
      QuoteCustomerModel(
        id: customer.id,
        name: customerName(customer),
        phone: customer.phone,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(quoteEditorProvider(widget.target));
    final canViewCustomers = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission('customer.view') ?? false,
      ),
    );
    final editing = widget.target.quoteId != null;
    final customer = state.customer;
    final days = state.validityDays;
    final expiresAt = days == null
        ? state.source.value?.expiresAt
        : expirationFor(days, DateTime.now());
    final totals = state.totals;
    final failure = state.error ?? state.previewError;

    return CascaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          _Section(
            title: 'Cliente',
            child: Container(
              padding: const EdgeInsets.all(CascaSpacing.space3),
              decoration: BoxDecoration(
                borderRadius: CascaRadius.md,
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: CascaSpacing.space1,
                children: [
                  Text(
                    customer?.name ?? 'Público en general',
                    style: textTheme.titleSmall,
                  ),
                  if (customer?.phone case final phone?)
                    Text(phone, style: textTheme.bodySmall),
                  if (canViewCustomers)
                    Wrap(
                      spacing: CascaSpacing.space2,
                      children: [
                        CascaButton(
                          label: customer == null
                              ? 'Elegir cliente'
                              : 'Cambiar',
                          variant: CascaButtonVariant.text,
                          size: CascaButtonSize.sm,
                          onPressed: _chooseCustomer,
                        ),
                        if (customer != null)
                          CascaButton(
                            label: 'Quitar',
                            variant: CascaButtonVariant.text,
                            size: CascaButtonSize.sm,
                            onPressed: () => _controller.setCustomer(null),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          _Section(
            title: 'Vigencia',
            hint: expiresAt == null
                ? null
                : 'Válida hasta el ${formatDateTime(expiresAt)}',
            child: CascaSegmentedControl<int>(
              value: days ?? _keepValidity,
              segments: [
                if (editing)
                  const CascaSegment(value: _keepValidity, label: 'Actual'),
                for (final option in quoteValidityDays)
                  CascaSegment(value: option, label: '$option días'),
              ],
              onChanged: (value) => _controller.setValidity(
                value == _keepValidity ? null : value,
              ),
            ),
          ),
          _Section(
            title: 'Notas',
            child: CascaInput(
              controller: _notes,
              lines: _notesLines,
              maxLength: _maxNotesLength,
              hintText: 'Condiciones, tiempos de entrega... (opcional)',
              onChanged: _controller.setNotes,
            ),
          ),
          Divider(height: 1, color: colors.border),
          if (state.calculating)
            const CascaSkeleton(height: CascaSpacing.space8)
          else if (totals != null)
            QuoteTotalsBreakdown(totals),
          if (failure != null)
            Text(
              failure,
              style: textTheme.bodyMedium?.copyWith(color: colors.danger),
            ),
          if (state.previewError != null)
            CascaButton(
              label: 'Volver a calcular',
              variant: CascaButtonVariant.secondary,
              onPressed: _controller.retryPreview,
            ),
          CascaButton(
            label: editing ? 'Guardar cambios' : 'Guardar cotización',
            size: CascaButtonSize.lg,
            fullWidth: true,
            loading: state.saving,
            onPressed: state.canSave ? widget.onSave : null,
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.hint});

  final String title;
  final Widget child;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space2,
      children: [
        Text(title, style: textTheme.titleSmall),
        child,
        if (hint case final hint?) Text(hint, style: textTheme.bodySmall),
      ],
    );
  }
}
