import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/printing/ticket_print_button.dart';
import 'package:casca_app/core/printing/ticket_print_controller.dart';
import 'package:casca_app/core/printing/ticket_printer_settings.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_picker_modal.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/presentation/providers/sales_providers.dart';
import 'package:casca_app/features/sales/presentation/widgets/sale_cancel_modal.dart';
import 'package:casca_app/features/sales/presentation/widgets/sale_detail_cards.dart';
import 'package:casca_app/features/sales/presentation/widgets/sale_detail_skeleton.dart';
import 'package:casca_app/features/sales/presentation/widgets/sale_history_card.dart';
import 'package:casca_app/features/sales/presentation/widgets/sale_items_card.dart';
import 'package:casca_app/features/sales/presentation/widgets/sale_referrer_modal.dart';
import 'package:casca_app/features/sales/presentation/widgets/sale_return_modal.dart';
import 'package:casca_app/shared/ui/casca_action_menu.dart';
import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_more_button.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const String _title = 'Detalle de la venta';

class SaleDetailPage extends ConsumerWidget {
  const SaleDetailPage({
    super.key,
    required this.saleId,
    this.shiftId,
    this.referrerId,
  });

  final String saleId;
  final String? shiftId;
  final String? referrerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (backLabel, backRoute) = switch ((shiftId, referrerId)) {
      (final shiftId?, _) => ('Turno', AppRoutes.shiftDetailFor(shiftId)),
      (_, final referrerId?) => (
        'Referidor',
        AppRoutes.referrerFor(referrerId),
      ),
      _ => ('Ventas realizadas', AppRoutes.sales),
    };
    void back() => context.go(backRoute);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: _content(context, ref, backLabel, back),
    );
  }

  Future<void> _addReferrer(BuildContext context, SaleDetailModel sale) async {
    final referrer = await showCascaModal<ReferrerModel>(
      context: context,
      builder: (_) => const ReferrerPickerModal(),
    );
    if (referrer == null || !context.mounted) return;
    await showCascaModal<void>(
      context: context,
      dismissible: false,
      builder: (_) =>
          SaleReferrerModal(saleId: saleId, sale: sale, referrer: referrer),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    String backLabel,
    VoidCallback back,
  ) {
    final state = ref.watch(saleDetailProvider(saleId));
    final sale = state.value;
    final error = state.error;

    if (state.isLoading && (sale == null || state.isReloading)) {
      return const SaleDetailSkeleton();
    }

    if (sale == null || error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: pagePadding(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: CascaSpacing.space3,
            children: [
              Text(
                apiErrorMessage(
                  error ?? Object(),
                  'No fue posible cargar el detalle de la venta.',
                  forbidden: 'No tienes permiso para ver las ventas.',
                ),
                textAlign: TextAlign.center,
              ),
              CascaButton(
                label: 'Reintentar',
                variant: CascaButtonVariant.secondary,
                onPressed: () => ref.invalidate(saleDetailProvider(saleId)),
              ),
              CascaBreadcrumb(
                parent: CascaCrumb(label: backLabel, onTap: back),
              ),
            ],
          ),
        ),
      );
    }

    final ticket = sale.ticket;
    final settings = ref.watch(ticketPrinterSettingsProvider);
    final printer = settings.device;
    final printing =
        ticket != null &&
        ref.watch(ticketPrintControllerProvider(ticket.saleNumber)).isLoading;
    void printOrder(SaleTicket ticket) => ref
        .read(
          ticketPrintControllerProvider(orderPrintId(ticket.saleNumber))
              .notifier,
        )
        .printOrder(ticket, reprint: true);
    final printingOrder =
        ticket != null &&
        ref
            .watch(
              ticketPrintControllerProvider(orderPrintId(ticket.saleNumber)),
            )
            .isLoading;
    final menu = [
      if (ticket != null)
        CascaActionMenuItem(
          id: 'reprint',
          label: 'Reimprimir ticket',
          icon: CascaIcons.print,
          disabled: printer == null || printing,
          onSelected: () => ref
              .read(ticketPrintControllerProvider(ticket.saleNumber).notifier)
              .printSale(ticket, reprint: true),
        ),
      if (ticket != null && settings.printOrder)
        CascaActionMenuItem(
          id: 'order',
          label: 'Imprimir comanda',
          icon: CascaIcons.print,
          disabled: settings.orderDevice == null || printingOrder,
          onSelected: () => printOrder(ticket),
        ),
      if (sale.canAddReferrer)
        CascaActionMenuItem(
          id: 'referrer',
          label: 'Agregar referidor',
          icon: CascaIcons.users,
          onSelected: () => _addReferrer(context, sale),
        ),
      if (sale.canReturn || sale.returnUnavailableReason != null)
        CascaActionMenuItem(
          id: 'return',
          label: 'Registrar devolución',
          icon: CascaIcons.arrowLeft,
          onSelected: () => showCascaModal<void>(
            context: context,
            size: CascaModalSize.lg,
            dismissible: !sale.canReturn,
            builder: (_) => sale.canReturn
                ? SaleReturnModal(saleId: saleId, sale: sale)
                : _UnavailableModal(
                    title: 'No se puede registrar la devolución',
                    reason: sale.returnUnavailableReason!,
                  ),
          ),
        ),
      if (sale.canCancel || sale.cancelUnavailableReason != null)
        CascaActionMenuItem(
          id: 'cancel',
          label: 'Cancelar venta',
          icon: CascaIcons.xmark,
          danger: sale.canCancel,
          onSelected: () => showCascaModal<void>(
            context: context,
            dismissible: !sale.canCancel,
            builder: (_) => sale.canCancel
                ? SaleCancelModal(saleId: saleId, sale: sale)
                : _UnavailableModal(
                    title: 'No se puede cancelar la venta',
                    reason: sale.cancelUnavailableReason!,
                  ),
          ),
        ),
    ];

    return CascaRefresh(
      onRefresh: ref.read(saleDetailProvider(saleId).notifier).refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pagePadding(context),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: saleDetailMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: CascaSpacing.space4,
              children: [
                CascaPageHeader(
                  title: _title,
                  subtitle: 'Productos, pagos e importes.',
                  parent: CascaCrumb(label: backLabel, onTap: back),
                  inlineAction: true,
                  action: menu.isEmpty
                      ? null
                      : CascaActionMenu(
                          semanticLabel: 'Más acciones de la venta',
                          sections: [CascaActionMenuSection(items: menu)],
                          child: const CascaMoreButton(),
                        ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SaleHeaderCard(sale: sale),
                    if (ticket != null)
                      TicketPrintStatus(ticketId: ticket.saleNumber),
                    if (ticket != null && settings.printOrder)
                      OrderPrintStatus(
                        saleNumber: ticket.saleNumber,
                        onRetry: () => printOrder(ticket),
                      ),
                  ],
                ),
                SaleItemsCard(sale: sale),
                if (sale.history.isNotEmpty)
                  SaleHistoryCard(history: sale.history),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnavailableModal extends StatelessWidget {
  const _UnavailableModal({required this.title, required this.reason});

  final String title;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return CascaModal(
      title: title,
      actions: [
        CascaButton(
          label: 'Entendido',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Text(reason, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
