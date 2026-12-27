import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/customers/customer_selector.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_picker_modal.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_referrer_provider.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PosReferrerField extends ConsumerWidget {
  const PosReferrerField({super.key});

  Future<void> _choose(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(saleReferrerProvider.notifier);
    final referrer = await showCascaModal<ReferrerModel>(
      context: context,
      builder: (_) => const ReferrerPickerModal(),
    );
    if (referrer != null) controller.select(referrer);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canSelect = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission(selectReferrerPermission) ?? false,
      ),
    );
    if (!canSelect) return const SizedBox.shrink();

    final referrer = ref.watch(saleReferrerProvider);
    final offline = ref.watch(offlineModeProvider);
    if (referrer == null && offline) return const SizedBox.shrink();
    void choose() => _choose(context, ref);

    return Padding(
      padding: const EdgeInsets.only(bottom: CascaSpacing.space3),
      child: referrer == null
          ? Align(
              alignment: Alignment.centerLeft,
              child: CascaLink(
                label: 'Agregar referidor',
                color: context.casca.textSecondary,
                onTap: choose,
              ),
            )
          : CustomerSelector(
              label: 'Referidor',
              name: referrer.name,
              emptyLabel: '',
              onChoose: offline ? null : choose,
              onClear: () =>
                  ref.read(saleReferrerProvider.notifier).select(null),
            ),
    );
  }
}
