import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/utils/refreshable_notifier.dart';
import 'package:casca_app/features/products/data/models/modifier_group_model.dart';
import 'package:casca_app/features/products/data/modifier_group_repository.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final modifierGroupsProvider = refreshableProvider<List<ModifierGroupModel>>(
  (read) => read(modifierGroupRepositoryProvider).getAll(),
);

String? modifierGroupSaveError(Object? error) => error == null
    ? null
    : apiErrorMessage(
        error,
        'No fue posible guardar las opciones.',
        forbidden: 'No tienes permiso para modificar las opciones.',
      );

class ModifierGroupFormController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<ModifierGroupModel?> save(
    ModifierGroupDraft draft, {
    String? groupId,
  }) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    final keepAlive = ref.keepAlive();
    final repository = ref.read(modifierGroupRepositoryProvider);
    final request = toModifierGroupRequest(draft, isEdit: groupId != null);
    final result = await AsyncValue.guard(
      () => groupId == null
          ? repository.create(request)
          : repository.update(groupId, request),
    );
    if (ref.mounted) {
      if (!result.hasError) ref.invalidate(modifierGroupsProvider);
      state = result;
    }
    keepAlive.close();
    return result.value;
  }
}

final modifierGroupFormProvider =
    NotifierProvider.autoDispose<ModifierGroupFormController, AsyncValue<void>>(
      ModifierGroupFormController.new,
    );
