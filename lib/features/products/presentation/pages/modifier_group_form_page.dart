import 'dart:convert';

import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/core/routing/unsaved_changes.dart';
import 'package:casca_app/features/products/data/models/modifier_group_model.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:casca_app/features/products/presentation/providers/modifier_group_providers.dart';
import 'package:casca_app/features/products/presentation/widgets/modifier_group_editor.dart';
import 'package:casca_app/features/products/presentation/widgets/modifier_group_fields.dart';
import 'package:casca_app/features/products/presentation/widgets/modifier_group_preview.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_footer.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_skeleton.dart';
import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _maxWidth = 1200;
const double _wideWidth = 860;

class ModifierGroupFormPage extends ConsumerWidget {
  const ModifierGroupFormPage({super.key, this.groupId});

  final String? groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.modifierGroups);
      },
      child: _content(context, ref),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(modifierGroupsProvider);
    final id = groupId;
    if (id == null) return const _ModifierGroupForm();

    final group = groups.value?.where((group) => group.id == id).firstOrNull;
    if (group != null) {
      return _ModifierGroupForm(key: ValueKey(id), group: group);
    }
    if (groups.isLoading) return const ProductFormSkeleton();

    final error = groups.error;
    return Center(
      child: Padding(
        padding: pagePadding(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: CascaSpacing.space4,
          children: [
            Text(
              error == null
                  ? 'No se encontraron estas opciones.'
                  : apiErrorMessage(
                      error,
                      'No fue posible obtener las opciones.',
                    ),
              textAlign: TextAlign.center,
            ),
            CascaButton(
              label: 'Reintentar',
              variant: CascaButtonVariant.secondary,
              onPressed: () => ref.invalidate(modifierGroupsProvider),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModifierGroupForm extends ConsumerStatefulWidget {
  const _ModifierGroupForm({super.key, this.group});

  final ModifierGroupModel? group;

  @override
  ConsumerState<_ModifierGroupForm> createState() => _ModifierGroupFormState();
}

class _ModifierGroupFormState extends ConsumerState<_ModifierGroupForm> {
  late final _fields = ModifierGroupFields(widget.group);
  late final UnsavedChanges _unsavedChanges;
  late final String _initialValues;
  String? _problem;
  bool _saved = false;

  String get _values =>
      jsonEncode(toModifierGroupRequest(_fields.draft, isEdit: true));

  @override
  void initState() {
    super.initState();
    _initialValues = _values;
    _unsavedChanges = ref.read(unsavedChangesProvider)
      ..watch(_hasUnsavedChanges);
  }

  bool _hasUnsavedChanges() => !_saved && _values != _initialValues;

  @override
  void dispose() {
    _unsavedChanges.release(_hasUnsavedChanges);
    _fields.dispose();
    super.dispose();
  }

  void _exit() => context.go(AppRoutes.modifierGroups);

  Future<void> _save() async {
    final problem = _fields.problem(
      ref.read(modifierGroupsProvider).value ?? const [],
    );
    setState(() => _problem = problem);
    if (problem != null) return;

    final saved = await ref
        .read(modifierGroupFormProvider.notifier)
        .save(_fields.draft, groupId: widget.group?.id);
    if (saved == null || !mounted) return;
    _saved = true;
    _exit();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(modifierGroupFormProvider);
    final editor = ModifierGroupEditor(
      fields: _fields,
      onChanged: () => setState(() {}),
    );
    final preview = ModifierGroupPreview(group: _fields.preview);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: pagePadding(context),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: LayoutBuilder(
                  builder: (context, constraints) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: CascaSpacing.space4,
                    children: [
                      CascaBreadcrumb(
                        parent: CascaCrumb(
                          label: 'Opciones y extras',
                          onTap: _exit,
                        ),
                        title: widget.group == null
                            ? 'Nuevas opciones'
                            : 'Editar opciones',
                      ),
                      if (constraints.maxWidth >= _wideWidth)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: CascaSpacing.space4,
                          children: [
                            Expanded(flex: 3, child: editor),
                            Expanded(flex: 2, child: preview),
                          ],
                        )
                      else ...[
                        editor,
                        preview,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        ProductFormFooter(
          maxWidth: _maxWidth,
          messages: [?_problem ?? modifierGroupSaveError(state.error)],
          cancelLabel: 'Cancelar',
          saveLabel: 'Guardar opciones',
          saving: state.isLoading,
          onCancel: _exit,
          onSave: _save,
        ),
      ],
    );
  }
}
