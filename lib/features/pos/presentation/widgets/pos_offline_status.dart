import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/core/sync/offline_rules.dart';
import 'package:casca_app/core/sync/pending_sales_repository.dart';
import 'package:casca_app/core/sync/sales_sync_controller.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_pending_sales_modal.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PosOfflineStatus extends ConsumerWidget {
  const PosOfflineStatus({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(offlineSalesEnabledProvider)) return const SizedBox.shrink();

    final offline = ref.watch(offlineModeProvider);
    final sending = ref.watch(salesSyncProvider.select((s) => s.sending));
    final sales = ref.watch(pendingSalesProvider);
    final problems = sales.where((sale) => sale.hasProblem).length;
    final pending = sales.length - problems;
    if (!offline && sales.isEmpty) return const SizedBox.shrink();

    final status = [
      if (offline) 'Sin internet',
      if (pending > 0)
        !offline && sending
            ? 'Enviando ventas… quedan $pending'
            : pendingSalesText(pending),
    ].join(' · ');
    final timeMessage = offline
        ? offlineTimeMessage(ref.watch(offlineTimeLeftProvider))
        : null;

    return Padding(
      padding: const EdgeInsets.only(top: CascaSpacing.space2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CascaSpacing.space2,
        children: [
          Semantics(
            button: true,
            child: CascaPressable(
              onTap: () => showCascaModal<void>(
                context: context,
                builder: (_) => const PosPendingSalesModal(),
              ),
              child: Wrap(
                spacing: CascaSpacing.space2,
                runSpacing: CascaSpacing.space1,
                children: [
                  if (status.isNotEmpty)
                    CascaStatusChip(
                      label: status,
                      tone: offline
                          ? CascaChipTone.warning
                          : CascaChipTone.info,
                    ),
                  if (problems > 0)
                    CascaStatusChip(
                      label: problemSalesText(problems),
                      tone: CascaChipTone.danger,
                    ),
                ],
              ),
            ),
          ),
          if (timeMessage != null)
            Text(
              timeMessage,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.casca.warning),
            ),
        ],
      ),
    );
  }
}
