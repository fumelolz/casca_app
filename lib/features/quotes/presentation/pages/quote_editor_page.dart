import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/core/routing/unsaved_changes.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:casca_app/features/quotes/presentation/providers/quote_editor_provider.dart';
import 'package:casca_app/features/quotes/presentation/widgets/quote_lines_card.dart';
import 'package:casca_app/features/quotes/presentation/widgets/quote_product_search.dart';
import 'package:casca_app/features/quotes/presentation/widgets/quote_summary_card.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _sideBreakpoint = 960;
const double _sideWidth = 360;
const double _contentMaxWidth = 1200;

class QuoteEditorPage extends ConsumerStatefulWidget {
  const QuoteEditorPage({super.key, this.quoteId, this.copyFrom});

  final String? quoteId;
  final String? copyFrom;

  @override
  ConsumerState<QuoteEditorPage> createState() => _QuoteEditorPageState();
}

class _QuoteEditorPageState extends ConsumerState<QuoteEditorPage> {
  late final UnsavedChanges _unsavedChanges;
  late final QuoteEditorTarget _target = (
    quoteId: widget.quoteId,
    copyFrom: widget.copyFrom,
  );

  bool _hasUnsavedChanges() => ref.read(quoteEditorProvider(_target)).dirty;

  @override
  void initState() {
    super.initState();
    _unsavedChanges = ref.read(unsavedChangesProvider)
      ..watch(_hasUnsavedChanges);
  }

  @override
  void dispose() {
    _unsavedChanges.release(_hasUnsavedChanges);
    super.dispose();
  }

  void _back() {
    final id = widget.quoteId;
    context.go(id == null ? AppRoutes.quotes : AppRoutes.quoteFor(id));
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final id = await ref.read(quoteEditorProvider(_target).notifier).save();
    if (id != null && mounted) context.go(AppRoutes.quoteFor(id));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final source = ref.watch(
      quoteEditorProvider(_target).select((s) => s.source),
    );
    final quote = source.value;
    final sourceError = source.error;
    final editing = widget.quoteId != null;
    final locked =
        editing && quote != null && quote.status != QuoteStatus.pending;

    if (source.isLoading) {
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

    if (sourceError != null || locked) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: CascaSpacing.space3,
          children: [
            Text(
              sourceError == null
                  ? 'Solo se pueden editar cotizaciones vigentes.'
                  : apiErrorMessage(
                      sourceError,
                      'No fue posible obtener la cotización.',
                    ),
              textAlign: TextAlign.center,
            ),
            if (sourceError != null)
              CascaButton(
                label: 'Reintentar',
                variant: CascaButtonVariant.secondary,
                onPressed: () =>
                    ref.read(quoteEditorProvider(_target).notifier).load(),
              ),
            CascaBreadcrumb(
              parent: CascaCrumb(
                label: editing ? 'Cotización' : 'Cotizaciones',
                onTap: _back,
              ),
            ),
          ],
        ),
      );
    }

    final products = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space4,
      children: [
        QuoteProductSearch(target: _target),
        QuoteLinesCard(target: _target),
      ],
    );
    final summary = QuoteSummaryCard(target: _target, onSave: _save);

    return SingleChildScrollView(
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
                title: editing ? 'Editar' : 'Nueva cotización',
                subtitle: widget.copyFrom == null
                    ? 'Arma la propuesta y define hasta cuándo es válida.'
                    : 'Copia de ${quote?.quoteNumber ?? ''} con precios '
                          'actuales.',
                parent: CascaCrumb(
                  label: editing
                      ? quote?.quoteNumber ?? 'Cotización'
                      : 'Cotizaciones',
                  onTap: _back,
                ),
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < _sideBreakpoint) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: CascaSpacing.space4,
                      children: [products, summary],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: CascaSpacing.space4,
                    children: [
                      Expanded(child: products),
                      SizedBox(width: _sideWidth, child: summary),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
