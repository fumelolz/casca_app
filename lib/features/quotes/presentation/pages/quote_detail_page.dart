import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:casca_app/features/quotes/domain/quote_rules.dart';
import 'package:casca_app/features/quotes/presentation/providers/quote_list_providers.dart';
import 'package:casca_app/features/quotes/presentation/widgets/quote_common.dart';
import 'package:casca_app/features/quotes/presentation/widgets/quote_convert_modals.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:casca_app/shared/ui/casca_table.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _sideBreakpoint = 960;
const double _sideWidth = 340;
const double _contentMaxWidth = 1200;

class QuoteDetailPage extends ConsumerWidget {
  const QuoteDetailPage({super.key, required this.quoteId});

  final String quoteId;

  Future<void> _convert(
    BuildContext context,
    WidgetRef ref,
    QuoteDetailModel quote,
  ) async {
    ref.read(quoteActionProvider(quoteId).notifier).reset();
    final result = await showCascaModal<QuoteSale>(
      context: context,
      builder: (_) => QuotePaymentModal(
        quoteId: quoteId,
        totalCents: toCents(quote.totals.total),
      ),
    );
    if (result == null || !context.mounted) return;
    await showCascaModal<void>(
      context: context,
      builder: (_) => QuoteSaleSuccessModal(result),
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(quoteActionProvider(quoteId).notifier);
    final confirmed = await showCascaConfirm(
      context: context,
      title: '¿Cancelar la cotización?',
      message: 'Ya no podrá convertirse en venta. Podrás duplicarla si la necesitas.',
      confirmLabel: 'Cancelar cotización',
      cancelLabel: 'Volver',
      danger: true,
    );
    if (confirmed) await controller.cancel();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.quotes);
      },
      child: _content(context, ref),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(quoteDetailProvider(quoteId));
    final action = ref.watch(quoteActionProvider(quoteId));
    final session = ref.watch(authControllerProvider.select((s) => s.session));
    final quote = detail.value;
    final error = detail.error;

    void back() => context.go(AppRoutes.quotes);

    if (quote == null) {
      if (error == null || detail.isLoading) {
        return Padding(
          padding: pagePadding(context),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CascaSpacing.space4,
            children: [
              CascaSkeleton(height: CascaSpacing.space8),
              CascaSkeleton(height: CascaSpacing.space8),
              CascaSkeleton(height: CascaSpacing.space8),
            ],
          ),
        );
      }
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: CascaSpacing.space3,
          children: [
            Text(
              apiErrorMessage(
                error,
                'No fue posible obtener la cotización.',
                forbidden: 'No tienes permiso para ver las cotizaciones.',
              ),
              textAlign: TextAlign.center,
            ),
            CascaButton(
              label: 'Reintentar',
              variant: CascaButtonVariant.secondary,
              onPressed: () => ref.invalidate(quoteDetailProvider(quoteId)),
            ),
            CascaBreadcrumb(
              parent: CascaCrumb(label: 'Cotizaciones', onTap: back),
            ),
          ],
        ),
      );
    }

    bool can(String permission) => session?.hasPermission(permission) ?? false;
    final pending = quote.status == QuoteStatus.pending;
    final open = pending || quote.status == QuoteStatus.expired;
    final canConvert = pending && can('quote.convert') && can('sale.create');
    final actions = [
      if (canConvert)
        CascaButton(
          label: 'Convertir en venta',
          loading: action.busy,
          onPressed: () => _convert(context, ref, quote),
        ),
      if (pending && can('quote.update'))
        CascaButton(
          label: 'Editar',
          variant: CascaButtonVariant.secondary,
          onPressed: action.busy
              ? null
              : () => context.go(AppRoutes.quoteEditFor(quote.id)),
        ),
      if (can('quote.create'))
        CascaButton(
          label: pending ? 'Duplicar' : 'Cotizar de nuevo',
          variant: CascaButtonVariant.secondary,
          onPressed: action.busy
              ? null
              : () => context.go(AppRoutes.quoteCopyOf(quote.id)),
        ),
      if (open && can('quote.cancel'))
        CascaButton(
          label: 'Cancelar cotización',
          variant: CascaButtonVariant.dangerOutlined,
          onPressed: action.busy ? null : () => _cancel(context, ref),
        ),
    ];
    final failure = action.error;
    final items = _Items(quote.totals.items);
    final summary = _Summary(quote, canSeeSale: can('sale.view'));

    return CascaRefresh(
      onRefresh: ref.read(quoteDetailProvider(quoteId).notifier).refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pagePadding(context),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: CascaSpacing.space4,
              children: [
                CascaPageHeader(
                  title: quote.quoteNumber,
                  subtitle: quote.customer?.name ?? 'Público en general',
                  parent: CascaCrumb(label: 'Cotizaciones', onTap: back),
                ),
                if (actions.isNotEmpty)
                  Wrap(
                    spacing: CascaSpacing.space3,
                    runSpacing: CascaSpacing.space2,
                    children: actions,
                  ),
                if (failure != null)
                  Text(
                    failure,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: context.casca.danger),
                  ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < _sideBreakpoint) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: CascaSpacing.space4,
                        children: [summary, items],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: CascaSpacing.space4,
                      children: [
                        Expanded(child: items),
                        SizedBox(width: _sideWidth, child: summary),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.quote, {required this.canSeeSale});

  final QuoteDetailModel quote;
  final bool canSeeSale;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final open =
        quote.status == QuoteStatus.pending ||
        quote.status == QuoteStatus.expired;
    final notes = quote.notes;

    Widget entry(String label, String value, {String? detail}) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: textTheme.bodySmall),
          Text(value, style: textTheme.titleSmall),
          if (detail != null)
            Text(
              detail,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
        ],
      );
    }

    return CascaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: QuoteStatusChip(quote.status),
          ),
          entry('Creada', formatDateTime(quote.createdAt)),
          entry(
            'Válida hasta',
            formatDateTime(quote.expiresAt),
            detail: open
                ? expirationText(quote.expiresAt, DateTime.now())
                : null,
          ),
          if (quote.customer case final customer?)
            entry('Cliente', customer.name, detail: customer.phone),
          if (quote.saleNumber case final number?)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Venta', style: textTheme.bodySmall),
                if (quote.saleId case final saleId? when canSeeSale)
                  CascaLink(
                    label: number,
                    onTap: () => context.go(AppRoutes.saleDetailFor(saleId)),
                  )
                else
                  Text(number, style: textTheme.titleSmall),
              ],
            ),
          if (notes != null && notes.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notas', style: textTheme.bodySmall),
                Text(notes, style: textTheme.bodyMedium),
              ],
            ),
          Divider(height: 1, color: colors.border),
          QuoteTotalsBreakdown(quote.totals),
        ],
      ),
    );
  }
}

class _Items extends StatelessWidget {
  const _Items(this.items);

  final List<QuoteItemModel> items;

  CascaTableColumn<QuoteItemModel> _amount(
    String id,
    String header,
    String Function(QuoteItemModel item) value, {
    bool compact = false,
  }) {
    return CascaTableColumn(
      id: id,
      header: header,
      flex: 2,
      align: CascaTableAlign.end,
      showOnCompact: compact,
      cellBuilder: (context, item) =>
          Text(value(item), style: Theme.of(context).textTheme.bodyMedium),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          _table(compact: constraints.maxWidth < cascaTableCompactBreakpoint),
    );
  }

  Widget _table({required bool compact}) {
    return CascaTable<QuoteItemModel>(
      columns: [
        CascaTableColumn(
          id: 'product',
          header: 'Producto',
          flex: 5,
          showOnCompact: true,
          cellBuilder: (context, item) => Padding(
            padding: const EdgeInsets.symmetric(vertical: CascaSpacing.space2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.displayName,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (compact)
                  Text(
                    '${formatQuantity(item.quantity)} × '
                    '${formatMoney(item.unitPrice)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ),
        _amount('quantity', 'Cantidad', (i) => formatQuantity(i.quantity)),
        _amount('price', 'Precio', (i) => formatMoney(i.unitPrice)),
        _amount(
          'total',
          'Total',
          (i) => formatMoney(i.lineTotal),
          compact: true,
        ),
      ],
      rows: items,
      rowKey: (item) => item.key,
      pageSize: items.isEmpty ? 1 : items.length,
    );
  }
}
