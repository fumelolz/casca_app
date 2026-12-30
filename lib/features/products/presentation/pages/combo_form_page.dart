import 'dart:convert';

import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/core/routing/unsaved_changes.dart';
import 'package:casca_app/features/products/data/models/combo_model.dart';
import 'package:casca_app/features/products/domain/combo_form_rules.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:casca_app/features/products/presentation/providers/combo_providers.dart';
import 'package:casca_app/features/products/presentation/providers/product_form_provider.dart';
import 'package:casca_app/features/products/presentation/providers/product_photos_provider.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_checkout_preview.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_data_card.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_part_card.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_part_editor.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_pricing_card.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_product_modal.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_footer.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_skeleton.dart';
import 'package:casca_app/features/products/presentation/widgets/product_thumbnail.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_action_menu.dart';
import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _maxWidth = 1200;
const double _wideWidth = 860;
const Duration _scrollDuration = Duration(milliseconds: 240);

String _exitRoute(String? comboId) =>
    comboId == null ? AppRoutes.products : AppRoutes.productDetailFor(comboId);

class ComboFormPage extends ConsumerWidget {
  const ComboFormPage({super.key, this.comboId});

  final String? comboId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(_exitRoute(comboId));
      },
      child: _content(context, ref),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref) {
    final id = comboId;
    if (id == null) return const _ComboForm();

    final combo = ref.watch(comboProvider(id));
    final product = ref.watch(productDetailProvider(id));
    final error = combo.error ?? product.error;
    if (combo.value case final current? when product.hasValue) {
      return _ComboForm(key: ValueKey(current.id), current: current);
    }
    if (error == null) return const ProductFormSkeleton();

    return Center(
      child: Padding(
        padding: pagePadding(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: CascaSpacing.space4,
          children: [
            Text(
              apiErrorMessage(error, 'No fue posible obtener el combo.'),
              textAlign: TextAlign.center,
            ),
            CascaButton(
              label: 'Reintentar',
              variant: CascaButtonVariant.secondary,
              onPressed: () {
                ref.invalidate(comboProvider(id));
                ref.invalidate(productDetailProvider(id));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ComboForm extends ConsumerStatefulWidget {
  const _ComboForm({super.key, this.current});

  final ComboModel? current;

  @override
  ConsumerState<_ComboForm> createState() => _ComboFormState();
}

class _ComboFormState extends ConsumerState<_ComboForm> {
  ComboModel? get _current => widget.current;

  late final _data = ComboDataFields(
    name: _current?.name,
    price: _current == null
        ? null
        : formatQuantity(_current!.price).replaceAll(',', ''),
    description: _current?.description,
    barcode: _current?.barcode,
    categoryId: _current?.categoryId,
  );
  late final List<ComboPartFields> _parts = [
    for (final part in _current?.parts ?? const <ComboPartModel>[])
      ComboPartFields(part),
  ];
  late final UnsavedChanges _unsavedChanges;
  late final String _initialValues;
  bool _showMore = false;
  final _dataKey = GlobalKey();
  String? _problem;
  String? _createdId;
  bool _saved = false;

  ComboDraft get _draft => ComboDraft(
    name: _data.name.text,
    description: _data.description.text,
    barcode: _data.barcode.text,
    categoryId: _data.categoryId,
    price: parseAmount(_data.price.text),
    parts: [for (final part in _parts) part.value],
  );

  String get _values => jsonEncode(comboRequest(_draft));

  @override
  void initState() {
    super.initState();
    _initialValues = _values;
    _unsavedChanges = ref.read(unsavedChangesProvider)
      ..watch(_hasUnsavedChanges);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _calculate();
    });
  }

  bool _hasUnsavedChanges() {
    if (_saved || _createdId != null) return false;
    return _values != _initialValues ||
        (_current == null &&
            ref.read(productPhotosProvider(null)).main != null);
  }

  @override
  void dispose() {
    _unsavedChanges.release(_hasUnsavedChanges);
    _data.dispose();
    for (final part in _parts) {
      part.dispose();
    }
    super.dispose();
  }

  void _calculate() {
    ref
        .read(comboPreviewProvider.notifier)
        .calculate(comboPreviewRequest(_draft.price, _draft.parts));
  }

  void _changed() {
    setState(() {});
    _calculate();
  }

  void _showPhotoField() {
    setState(() => _showMore = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_dataKey.currentContext case final data? when data.mounted) {
        Scrollable.ensureVisible(data, duration: _scrollDuration);
      }
    });
  }

  Future<void> _editPart(ComboPartFields part) => showComboPartEditor(
    context,
    part: part,
    onChanged: _changed,
    onAddChoice: () => _addChoice(part),
  );

  Future<void> _addIncluded() async {
    final picked = await pickComboProducts(
      context,
      limit: maxComboParts - _parts.length,
    );
    if (picked.isEmpty || !mounted) return;
    _parts.addAll([
      for (final (:choice, :pieces) in picked)
        ComboPartFields.product(choice, pieces: pieces),
    ]);
    _changed();
  }

  Future<void> _addChoice([ComboPartFields? part]) async {
    final picked = await pickComboProducts(
      context,
      choosing: true,
      added: {
        if (part != null)
          for (final choice in part.choices) choice.choice.sellableItemId,
      },
      minimum: part == null ? 2 : 1,
      limit: maxPartChoices - (part?.choices.length ?? 0),
    );
    if (picked.isEmpty || !mounted) return;
    final choices = [for (final (:choice, pieces: _) in picked) choice];
    if (part != null) {
      part.choices.addAll(choices.map(ComboChoiceFields.new));
      return _changed();
    }
    final added = ComboPartFields.choice(choices);
    _parts.add(added);
    _changed();
    await _editPart(added);
  }

  void _move(int from, int to) {
    _parts.insert(to, _parts.removeAt(from));
    _changed();
  }

  void _remove(ComboPartFields part) {
    _parts.remove(part);
    _changed();
    WidgetsBinding.instance.addPostFrameCallback((_) => part.dispose());
  }

  Future<void> _save() async {
    if (_createdId case final createdId?) return _uploadPhotos(createdId);

    final draft = _draft;
    final problem =
        comboProblem(draft) ??
        (_parts.any((part) => part.hasInvalidPrice)
            ? 'Revisa los costos adicionales.'
            : null);
    setState(() => _problem = problem);
    if (problem != null) return;

    final current = _current;
    final saved = await ref
        .read(comboFormProvider.notifier)
        .save(
          comboRequest(draft, version: current?.version),
          comboId: current?.id,
        );
    if (saved == null || !mounted) return;
    if (current != null) {
      _saved = true;
      return context.go(_exitRoute(current.id));
    }
    setState(() => _createdId = saved.id);
    await _uploadPhotos(saved.id);
  }

  Future<void> _uploadPhotos(String comboId) async {
    final uploaded = await ref
        .read(productPhotosProvider(null).notifier)
        .uploadPending(comboId);
    if (uploaded && mounted) context.go(AppRoutes.productDetailFor(comboId));
  }

  Widget _form() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space4,
      children: [
        ComboDataCard(
          key: _dataKey,
          fields: _data,
          onChanged: _changed,
          showMore: _showMore,
          onToggleMore: () => setState(() => _showMore = !_showMore),
          productId: _current?.id,
          currentCategoryId: _current?.categoryId,
          currentCategoryName: _current?.categoryName,
        ),
        _contents(),
        ComboPricingCard(
          price: _data.price,
          hasOptionalParts: _parts.any((part) => !part.isRequired),
        ),
      ],
    );
  }

  Widget _contents() {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return CascaCard(
      padding: const EdgeInsets.all(CascaSpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Row(
            spacing: CascaSpacing.space3,
            children: [
              const Expanded(
                child: ComboSectionTitle(
                  icon: CascaIcons.cube,
                  title: '¿Qué incluye el combo?',
                ),
              ),
              if (_parts.length < maxComboParts)
                CascaActionMenu(
                  semanticLabel: 'Agregar',
                  sections: [
                    CascaActionMenuSection(
                      items: [
                        CascaActionMenuItem(
                          id: 'included',
                          label: 'Producto siempre incluido',
                          onSelected: _addIncluded,
                        ),
                        CascaActionMenuItem(
                          id: 'choice',
                          label: 'Productos a elegir',
                          onSelected: _addChoice,
                        ),
                      ],
                    ),
                  ],
                  child: const _AddTrigger(),
                ),
            ],
          ),
          if (_parts.isEmpty)
            Text(
              'Agrega los productos del combo. Pueden ir siempre incluidos o ser a elegir.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
            )
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              proxyDecorator: (child, _, _) =>
                  Material(type: MaterialType.transparency, child: child),
              itemCount: _parts.length,
              onReorderItem: _move,
              itemBuilder: (_, index) {
                final part = _parts[index];
                return Padding(
                  key: ObjectKey(part),
                  padding: EdgeInsets.only(
                    bottom: index == _parts.length - 1
                        ? 0
                        : CascaSpacing.space3,
                  ),
                  child: ComboPartCard(
                    index: index,
                    part: part.value,
                    onEdit: () => _editPart(part),
                    onRemove: () => _remove(part),
                    onAddChoice: () => _addChoice(part),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _checkout() {
    final name = _data.name.text.trim();
    final main = ref.watch(
      productPhotosProvider(_current?.id).select((photos) => photos.main),
    );

    return ComboCheckoutPreview(
      name: name.isEmpty ? 'Nuevo combo' : name,
      price: parseAmount(_data.price.text) ?? 0,
      parts: {for (final part in _parts) part: part.value},
      photo: switch (main) {
        null => null,
        PhotoSlot(:final local?) => Image.memory(
          local.bytes,
          fit: BoxFit.cover,
        ),
        _ => ProductPicture(
          image: main.remote,
          fullSize: true,
          fit: BoxFit.cover,
        ),
      },
      onAddPhoto: _showPhotoField,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(comboFormProvider);
    final uploading = ref.watch(
      productPhotosProvider(_current?.id).select((photos) => photos.busy),
    );
    final saving = state.isLoading || (_current == null && uploading);
    final photosPending = _createdId != null && !saving;
    final isEdit = _current != null;
    final messages = [
      ?_problem,
      if (photosPending)
        'El combo se guardó, pero algunas fotos no se subieron.',
      if (state.error case final error?)
        apiErrorMessage(
          error,
          'No fue posible guardar el combo.',
          forbidden: 'No tienes permiso para guardar combos.',
        ),
    ];

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: pagePadding(context),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: Form(
                  onChanged: _changed,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= _wideWidth;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: CascaSpacing.space4,
                        children: [
                          CascaBreadcrumb(
                            parent: CascaCrumb(
                              label: isEdit ? 'Producto' : 'Productos',
                              onTap: () => context.go(_exitRoute(_current?.id)),
                            ),
                            title: isEdit ? 'Editar combo' : 'Nuevo combo',
                          ),
                          if (wide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: CascaSpacing.space4,
                              children: [
                                Expanded(flex: 3, child: _form()),
                                Expanded(flex: 2, child: _checkout()),
                              ],
                            )
                          else ...[
                            _form(),
                            _checkout(),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        ProductFormFooter(
          maxWidth: _maxWidth,
          messages: messages,
          cancelLabel: _createdId == null ? 'Cancelar' : 'Ir a la lista',
          saveLabel: _createdId == null ? 'Guardar combo' : 'Reintentar fotos',
          saving: saving,
          onCancel: () => context.go(_exitRoute(_current?.id)),
          onSave: _save,
        ),
      ],
    );
  }
}

class _AddTrigger extends StatelessWidget {
  const _AddTrigger();

  @override
  Widget build(BuildContext context) {
    final color = context.casca.primary;

    return Container(
      height: CascaSpacing.space8,
      padding: const EdgeInsets.symmetric(horizontal: CascaSpacing.space3),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: CascaRadius.sm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: CascaSpacing.space2,
        children: [
          CascaIcon(CascaIcons.plus, color: color),
          Text(
            'Agregar',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: color),
          ),
          CascaIcon(CascaIcons.chevronDown, color: color),
        ],
      ),
    );
  }
}
