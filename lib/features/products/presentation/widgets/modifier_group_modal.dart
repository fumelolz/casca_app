import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/products/presentation/providers/modifier_group_providers.dart';
import 'package:casca_app/features/products/presentation/widgets/modifier_group_editor.dart';
import 'package:casca_app/features/products/presentation/widgets/modifier_group_fields.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ModifierGroupModal extends ConsumerStatefulWidget {
  const ModifierGroupModal({super.key});

  @override
  ConsumerState<ModifierGroupModal> createState() => _ModifierGroupModalState();
}

class _ModifierGroupModalState extends ConsumerState<ModifierGroupModal> {
  final _fields = ModifierGroupFields();
  String? _problem;

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final problem = _fields.problem(
      ref.read(modifierGroupsProvider).value ?? const [],
    );
    setState(() => _problem = problem);
    if (problem != null) return;

    final saved = await ref
        .read(modifierGroupFormProvider.notifier)
        .save(_fields.draft);
    if (saved != null && mounted) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(modifierGroupFormProvider);
    final message = _problem ?? modifierGroupSaveError(state.error);

    return CascaModal(
      title: 'Nuevas opciones',
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: state.isLoading ? null : () => Navigator.of(context).pop(),
        ),
        CascaButton(
          label: 'Guardar opciones',
          loading: state.isLoading,
          onPressed: _save,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          ModifierGroupEditor(
            fields: _fields,
            onChanged: () => setState(() {}),
          ),
          if (message != null)
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.casca.danger),
            ),
        ],
      ),
    );
  }
}
