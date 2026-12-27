import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/printing/ticket_print_button.dart';
import 'package:casca_app/core/referrers/pay_commissions_modal.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_sale_provider.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PosSuccessModal extends StatelessWidget {
  const PosSuccessModal({super.key, required this.completed});

  final CompletedSale completed;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final sale = completed.sale;
    final received = completed.payment.receivedCents;
    final change = completed.payment.changeCents;
    final customer = sale.customerName;

    Widget row(String label, int cents, {bool strong = false}) {
      final style = strong ? textTheme.titleLarge : textTheme.bodyMedium;
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(formatMoney(cents / 100), style: style),
        ],
      );
    }

    return CascaModal(
      title: 'Venta registrada',
      actions: [
        CascaButton(
          label: 'Nueva venta',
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
            '¡Venta registrada!',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
          Text(
            completed.savedOffline
                ? 'Folio provisional: ${sale.saleNumber}'
                : 'Ticket ${sale.saleNumber}',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          if (completed.savedOffline)
            Text(
              'Venta guardada. Se enviará cuando vuelva el internet.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
          if (customer != null) Text(customer, textAlign: TextAlign.center),
          Text(
            formatMoney(sale.totalAmount),
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              fontSize: CascaFontSize.xxl,
              fontWeight: CascaFontWeight.semibold,
            ),
          ),
          if (received != null && change != null) ...[
            Divider(color: colors.border),
            row('Efectivo recibido', received),
            row('Cambio a entregar', change, strong: true),
          ],
          if (sale.ticket case final ticket?)
            TicketPrintButton(sale: ticket, justSold: true),
          if (sale.commission case final commission?)
            _PayCommission(
              commission: commission,
              soldAt: sale.ticket?.createdAt,
              savedOffline: completed.savedOffline,
            ),
        ],
      ),
    );
  }
}

class _PayCommission extends ConsumerStatefulWidget {
  const _PayCommission({
    required this.commission,
    required this.soldAt,
    required this.savedOffline,
  });

  final SaleCommissionModel commission;
  final DateTime? soldAt;
  final bool savedOffline;

  @override
  ConsumerState<_PayCommission> createState() => _PayCommissionState();
}

class _PayCommissionState extends ConsumerState<_PayCommission> {
  bool _decided = false;

  Future<void> _pay() async {
    setState(() => _decided = true);
    await showCascaModal<void>(
      context: context,
      dismissible: false,
      builder: (_) => PayCommissionsModal(
        referrerId: widget.commission.referrerId,
        commissionIds: {widget.commission.id},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final commission = widget.commission;
    final canPay = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission(payCommissionsPermission) ?? false,
      ),
    );

    final payableFrom = commission.payableFrom;
    final payable = isPayable(payableFrom, soldAt: widget.soldAt);
    final notice = !canPay
        ? null
        : widget.savedOffline
        ? 'Para pagarla necesitas internet.'
        : payable
        ? null
        : payableFromLabel(payableFrom!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space2,
      children: [
        Divider(color: context.casca.border),
        Text(
          'Comisión de ${commission.referrerName}: ${formatMoney(commission.amount)}',
          textAlign: TextAlign.center,
        ),
        if (notice != null)
          Text(
            notice,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.casca.textSecondary),
          ),
        if (canPay &&
            notice == null &&
            !_decided &&
            commission.status == pendingCommissionStatus)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: CascaSpacing.space2,
            children: [
              CascaButton(
                label: 'Pagar comisión',
                variant: CascaButtonVariant.secondary,
                onPressed: _pay,
              ),
              CascaButton(
                label: 'Después',
                variant: CascaButtonVariant.text,
                onPressed: () => setState(() => _decided = true),
              ),
            ],
          ),
      ],
    );
  }
}
