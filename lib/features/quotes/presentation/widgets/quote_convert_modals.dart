import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/payments/payment_modal.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/printing/ticket_print_button.dart';
import 'package:casca_app/features/quotes/data/quote_repository.dart';
import 'package:casca_app/features/quotes/presentation/providers/quote_list_providers.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class QuoteSale {
  const QuoteSale(this.sale, this.payment);

  final QuoteSaleModel sale;
  final Payment payment;
}

class QuotePaymentModal extends ConsumerStatefulWidget {
  const QuotePaymentModal({
    super.key,
    required this.quoteId,
    required this.totalCents,
  });

  final String quoteId;
  final int totalCents;

  @override
  ConsumerState<QuotePaymentModal> createState() => _QuotePaymentModalState();
}

class _QuotePaymentModalState extends ConsumerState<QuotePaymentModal> {
  Payment? _payment;

  @override
  Widget build(BuildContext context) {
    final provider = quoteActionProvider(widget.quoteId);
    final state = ref.watch(provider);

    ref.listen(provider, (previous, next) {
      final sale = next.sale;
      if (sale != null) {
        Navigator.of(context).pop(QuoteSale(sale, _payment!));
      }
    });

    return PaymentModal(
      title: 'Convertir en venta',
      submittingLabel: 'Registrando venta...',
      totalCents: widget.totalCents,
      submitting: state.busy,
      errorMessage: state.error,
      onPay: (payment) {
        _payment = payment;
        ref.read(provider.notifier).convert(payment);
      },
    );
  }
}

class QuoteSaleSuccessModal extends StatelessWidget {
  const QuoteSaleSuccessModal(this.result, {super.key});

  final QuoteSale result;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final change = result.payment.changeCents;

    return CascaModal(
      title: 'Venta registrada',
      actions: [
        CascaButton(
          label: 'Listo',
          size: CascaButtonSize.lg,
          fullWidth: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space3,
        children: [
          Center(
            child: CascaIcon(
              CascaIcons.circleCheck,
              size: CascaSpacing.space8,
              color: colors.success,
            ),
          ),
          Text(
            'Ticket ${result.sale.saleNumber}',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
          Text(
            formatMoney(result.sale.totalAmount),
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium,
          ),
          if (change != null)
            Text(
              'Cambio a entregar ${formatMoney(change / 100)}',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium,
            ),
          if (result.sale.ticket case final ticket?)
            TicketPrintButton(sale: ticket, justSold: true),
        ],
      ),
    );
  }
}
