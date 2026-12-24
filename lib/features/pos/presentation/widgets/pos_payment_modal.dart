import 'package:casca_app/core/payments/payment_modal.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/features/pos/domain/offline_sale_rules.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_sale_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PosPaymentModal extends ConsumerWidget {
  const PosPaymentModal({super.key, required this.totalCents});

  final int totalCents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sale = ref.watch(saleProvider);

    ref.listen(saleProvider, (previous, next) {
      final rejected = next.failure?.lineErrors.isNotEmpty ?? false;
      if (next.completed != null || rejected) {
        Navigator.of(context).pop(next.completed);
      }
    });

    return PaymentModal(
      title: 'Registrar Venta',
      submittingLabel: 'Registrando venta...',
      totalCents: totalCents,
      submitting: sale.submitting,
      errorMessage: sale.failure?.message,
      cashOnlyMessage: ref.watch(offlineModeProvider)
          ? offlineCashOnlyMessage
          : null,
      onPay: ref.read(saleProvider.notifier).submit,
    );
  }
}
