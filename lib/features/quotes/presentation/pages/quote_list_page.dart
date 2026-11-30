import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:casca_app/features/quotes/domain/quote_rules.dart';
import 'package:casca_app/features/quotes/presentation/providers/quote_list_providers.dart';
import 'package:casca_app/features/quotes/presentation/widgets/quote_common.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_filter_bar.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_table.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _wideBreakpoint = 820;
const String _publicCustomer = 'Público en general';
const int _allStatuses = -1;

class _Expiration extends StatelessWidget {
  const _Expiration(this.quote);

  final QuoteListItemModel quote;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final open =
        quote.status == QuoteStatus.pending ||
        quote.status == QuoteStatus.expired;
    final soon = isExpiringSoon(quote.status, quote.expiresAt, now);

    return Text(
      open
          ? expirationText(quote.expiresAt, now)
          : formatDateTime(quote.expiresAt),
      style: textTheme.bodyMedium?.copyWith(
        color: soon ? colors.warning : null,
        fontWeight: soon ? CascaFontWeight.semibold : null,
      ),
    );
  }
}

CascaTableColumn<QuoteListItemModel> _totalColumn() {
  return CascaTableColumn(
    id: 'total',
    header: 'Total',
    flex: 2,
    align: CascaTableAlign.end,
    sortable: true,
    showOnCompact: true,
    cellBuilder: (context, quote) => Text(
      formatMoney(quote.total),
      style: Theme.of(context).textTheme.titleSmall,
    ),
  );
}

final _wideColumns = <CascaTableColumn<QuoteListItemModel>>[
  CascaTableColumn(
    id: 'quotenumber',
    header: 'Folio',
    flex: 2,
    sortable: true,
    cellBuilder: (context, quote) =>
        Text(quote.quoteNumber, style: Theme.of(context).textTheme.bodyMedium),
  ),
  CascaTableColumn(
    id: 'customer',
    header: 'Cliente',
    flex: 3,
    cellBuilder: (context, quote) => Text(
      quote.customerName ?? _publicCustomer,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  ),
  CascaTableColumn(
    id: 'createdonutc',
    header: 'Creada',
    flex: 3,
    sortable: true,
    cellBuilder: (context, quote) => Text(
      formatDateTime(quote.createdAt),
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: context.casca.textSecondary),
    ),
  ),
  CascaTableColumn(
    id: 'expiresonutc',
    header: 'Vigencia',
    flex: 3,
    sortable: true,
    cellBuilder: (context, quote) => _Expiration(quote),
  ),
  CascaTableColumn(
    id: 'status',
    header: 'Estado',
    flex: 2,
    cellBuilder: (context, quote) => QuoteStatusChip(quote.status),
  ),
  _totalColumn(),
];

final _compactColumns = <CascaTableColumn<QuoteListItemModel>>[
  CascaTableColumn(
    id: 'summary',
    header: 'Cotización',
    flex: 3,
    showOnCompact: true,
    cellBuilder: (context, quote) => Padding(
      padding: const EdgeInsets.symmetric(vertical: CascaSpacing.space2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CascaSpacing.space1,
        children: [
          CascaTableTwoLineCell(
            title: quote.customerName ?? _publicCustomer,
            subtitle: quote.quoteNumber,
          ),
          _Expiration(quote),
        ],
      ),
    ),
  ),
  CascaTableColumn(
    id: 'total',
    header: 'Total',
    flex: 2,
    align: CascaTableAlign.end,
    showOnCompact: true,
    cellBuilder: (context, quote) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: CascaSpacing.space1,
      children: [
        Text(
          formatMoney(quote.total),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        QuoteStatusChip(quote.status),
      ],
    ),
  ),
];

class QuoteListPage extends ConsumerWidget {
  const QuoteListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotes = ref.watch(quoteListProvider);
    final query = ref.watch(quoteQueryProvider);
    final controller = ref.read(quoteQueryProvider.notifier);
    final page = quotes.value;
    final error = quotes.error;
    final canCreate = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission('quote.create') ?? false,
      ),
    );

    return CascaRefresh(
      onRefresh: ref.read(quoteListProvider.notifier).refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space5,
          children: [
            CascaPageHeader(
              title: 'Cotizaciones',
              subtitle:
                  'Da seguimiento a tus propuestas y conviértelas en venta.',
              action: canCreate
                  ? CascaButton(
                      label: 'Nueva cotización',
                      onPressed: () => context.go(AppRoutes.quoteNew),
                    )
                  : null,
            ),
            CascaFilterBar(
              searchHint: 'Buscar por folio o cliente',
              onSearchChanged: controller.setSearch,
              filter: CascaSelect<int>(
                value: query.status?.code ?? _allStatuses,
                options: const [
                  CascaSelectOption(value: 0, label: 'Vigentes'),
                  CascaSelectOption(value: 2, label: 'Vencidas'),
                  CascaSelectOption(value: 1, label: 'Convertidas'),
                  CascaSelectOption(value: 3, label: 'Canceladas'),
                  CascaSelectOption(value: _allStatuses, label: 'Todas'),
                ],
                onChanged: (code) => controller.setStatus(
                  code == _allStatuses ? null : QuoteStatus.fromCode(code),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) => CascaTable<QuoteListItemModel>(
                columns: constraints.maxWidth >= _wideBreakpoint
                    ? _wideColumns
                    : _compactColumns,
                rows: page?.items ?? const [],
                rowKey: (quote) => quote.id,
                loading: quotes.isLoading,
                errorMessage: error == null || quotes.isLoading
                    ? null
                    : apiErrorMessage(
                        error,
                        'No fue posible obtener las cotizaciones.',
                        forbidden:
                            'No tienes permiso para ver las cotizaciones.',
                      ),
                onRetry: () => ref.invalidate(quoteListProvider),
                emptyTitle: 'No hay cotizaciones.',
                emptyMessage: query.search.isEmpty
                    ? 'Cambia el filtro o crea una nueva cotización.'
                    : 'Prueba con otro folio o nombre de cliente.',
                sort: CascaTableSort(
                  query.effectiveSortColumn,
                  query.effectiveDescending
                      ? CascaSortDirection.desc
                      : CascaSortDirection.asc,
                ),
                onSortChanged: (sort) => controller.setSort(
                  sort?.columnId,
                  descending: sort?.direction == CascaSortDirection.desc,
                ),
                onRowTap: (quote) => context.go(AppRoutes.quoteFor(quote.id)),
                page: query.page,
                pageSize: quotePageSize,
                totalItems: page?.totalCount,
                onPageChanged: controller.setPage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
