import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';
import 'package:casca_app/features/inventory_counts/domain/inventory_count_rules.dart';
import 'package:casca_app/features/inventory_counts/presentation/providers/inventory_count_editor_provider.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/complete_count_modal.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_items_table.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_search_card.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_summary_card.dart';
import 'package:casca_app/features/inventory_counts/presentation/widgets/count_widgets.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _contentMaxWidth = 1200;

class InventoryCountDetailPage extends ConsumerStatefulWidget {
  const InventoryCountDetailPage({super.key, required this.countId});

  final String countId;

  @override
  ConsumerState<InventoryCountDetailPage> createState() =>
      _InventoryCountDetailPageState();
}

class _InventoryCountDetailPageState
    extends ConsumerState<InventoryCountDetailPage> {
  final _focusNodes = <String, FocusNode>{};
  bool _showAll = false;

  CountEditorController get _controller =>
      ref.read(countEditorProvider(widget.countId).notifier);

  FocusNode _focusNodeFor(String key) {
    return _focusNodes.putIfAbsent(key, FocusNode.new);
  }

  @override
  void dispose() {
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _focusItem(String key) {
    setState(() => _showAll = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final node = _focusNodes[key];
      final field = node?.context;
      if (node == null || field == null) return;
      node.requestFocus();
      Scrollable.ensureVisible(field, alignment: 0.5);
    });
  }

  Future<void> _complete() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final preview = await _controller.prepareCompletion();
    if (preview == null || !mounted) return;
    final canApprove =
        ref
            .read(authControllerProvider)
            .session
            ?.hasPermission('inventory.approve') ??
        false;
    final choice = await showCascaModal<CompleteCountChoice>(
      context: context,
      builder: (_) =>
          CompleteCountModal(preview: preview, canApprove: canApprove),
    );
    if (choice == null || !mounted) return;
    await _controller.complete(
      countMissingAsZero: choice.countMissingAsZero,
      defaultLossReason: choice.defaultLossReason,
    );
  }

  Future<void> _recount() async {
    final confirmed = await showCascaConfirm(
      context: context,
      title: '¿Pedir reconteo?',
      message:
          'Se marcan los productos con diferencia para contarlos de nuevo. El '
          'resto queda como está.',
      confirmLabel: 'Pedir reconteo',
      cancelLabel: 'Volver',
    );
    if (!confirmed || !mounted) return;
    final started = await _controller.startRecount();
    if (started && mounted) setState(() => _showAll = false);
  }

  Future<void> _cancel() async {
    final confirmed = await showCascaConfirm(
      context: context,
      title: '¿Cancelar el conteo?',
      message: 'El conteo se descarta y el inventario no cambia.',
      confirmLabel: 'Cancelar conteo',
      cancelLabel: 'Seguir contando',
      danger: true,
    );
    if (confirmed && mounted) await _controller.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.inventoryCounts);
      },
      child: _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final state = ref.watch(countEditorProvider(widget.countId));
    final session = ref.watch(authControllerProvider.select((s) => s.session));
    final count = state.count.value;
    final loadError = state.count.error;

    void back() => context.go(AppRoutes.inventoryCounts);

    if (count == null) {
      if (loadError == null) return const _DetailSkeleton();
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: CascaSpacing.space3,
          children: [
            Text(
              apiErrorMessage(
                loadError,
                'No fue posible obtener el conteo.',
                forbidden: 'No tienes permiso para ver este conteo.',
              ),
              textAlign: TextAlign.center,
            ),
            CascaButton(
              label: 'Reintentar',
              variant: CascaButtonVariant.secondary,
              onPressed: _controller.reload,
            ),
            CascaBreadcrumb(
              parent: CascaCrumb(label: 'Conteos de inventario', onTap: back),
            ),
          ],
        ),
      );
    }

    final inProgress = count.isInProgress;
    final canEdit =
        inProgress &&
        (session?.hasAnyPermission(const [
              'inventory.update',
              'inventory.count',
            ]) ??
            false);
    final canReview =
        inProgress && (session?.hasPermission('inventory.review') ?? false);
    final showExpected = !(count.isBlind && inProgress);
    final recounting = inProgress && count.recountRound > 0;
    final reversed = count.items.reversed.toList();
    final rows = recounting && !_showAll
        ? reversed.where(isInRecountView).toList()
        : reversed;
    final actionsDisabled = state.busy || state.saving || count.items.isEmpty;
    final error = state.error;
    final textTheme = Theme.of(context).textTheme;

    return CascaRefresh(
      onRefresh: _controller.pullRefresh,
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
                  title: 'Detalle del conteo',
                  subtitle: canEdit
                      ? 'Las cantidades se guardan automáticamente.'
                      : 'Productos contados y sus diferencias.',
                  parent: CascaCrumb(
                    label: 'Conteos de inventario',
                    onTap: back,
                  ),
                ),
                if (error != null)
                  CountNotice(error, tone: CascaChipTone.danger),
                CountSummaryCard(
                  count: count,
                  pending: state.pending,
                  showExpected: showExpected,
                  actions: [
                    if (canReview) ...[
                      CascaButton(
                        label: 'Cancelar conteo',
                        variant: CascaButtonVariant.dangerOutlined,
                        onPressed: state.busy ? null : _cancel,
                      ),
                      CascaButton(
                        label: 'Pedir reconteo',
                        variant: CascaButtonVariant.secondary,
                        onPressed: actionsDisabled ? null : _recount,
                      ),
                      CascaButton(
                        label: 'Completar conteo',
                        loading: state.busy,
                        onPressed: actionsDisabled ? null : _complete,
                      ),
                    ],
                  ],
                ),
                if (canEdit)
                  CountSearchCard(
                    countId: widget.countId,
                    onExisting: _focusItem,
                  ),
                Row(
                  spacing: CascaSpacing.space3,
                  children: [
                    Expanded(
                      child: Text(
                        '${recounting && !_showAll ? 'Por recontar' : 'Productos contados'}'
                        ' (${rows.length})',
                        style: textTheme.titleMedium,
                      ),
                    ),
                    if (state.saving)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          'Guardando...',
                          style: textTheme.bodySmall?.copyWith(
                            color: context.casca.textSecondary,
                          ),
                        ),
                      ),
                    if (recounting)
                      CascaButton(
                        label: _showAll ? 'Ver solo reconteo' : 'Ver todos',
                        variant: CascaButtonVariant.text,
                        onPressed: () => setState(() => _showAll = !_showAll),
                      ),
                  ],
                ),
                CountItemsTable(
                  items: rows,
                  pending: state.pending,
                  editable: canEdit,
                  showExpected: showExpected,
                  showFirstRound: recounting,
                  showLossReason:
                      count.status == InventoryCountStatus.completed &&
                      count.items.any((item) => item.lossReason != null),
                  focusNodeFor: _focusNodeFor,
                  onChanged: _controller.setCounted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: pagePadding(context),
      child: const Align(
        alignment: Alignment.topCenter,
        child: CascaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CascaSpacing.space4,
            children: [
              CascaSkeleton(height: CascaSpacing.space6),
              CascaSkeleton(height: CascaSpacing.space8),
              CascaSkeleton(height: CascaSpacing.space8),
              CascaSkeleton(height: CascaSpacing.space8),
            ],
          ),
        ),
      ),
    );
  }
}
