import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/core/sync/offline_rules.dart';
import 'package:casca_app/core/sync/pending_sales_repository.dart';
import 'package:casca_app/core/sync/sales_sync_controller.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> ensureConnection(BuildContext context, WidgetRef ref) async {
  if (!ref.read(offlineModeProvider)) return true;
  await _showNotice(context, 'Sin internet', needsConnectionMessage);
  return false;
}

Future<bool> ensureSalesSent(BuildContext context, WidgetRef ref) async {
  if (!ref.read(offlineSalesEnabledProvider)) return true;
  await ref.read(pendingSalesProvider.notifier).reload();
  if (!context.mounted) return false;

  final sales = ref.read(pendingSalesProvider);
  final problems = sales.where((sale) => sale.hasProblem).length;
  final unsent = sales.length - problems;
  if (unsent > 0) {
    ref.read(salesSyncProvider.notifier).wake().ignore();
    await _showNotice(context, 'Ventas sin enviar', unsentSalesMessage(unsent));
    return false;
  }
  if (problems == 0) return true;
  return showCascaConfirm(
    context: context,
    title: 'Ventas con problema',
    message: unregisteredSalesMessage(problems),
    confirmLabel: 'Continuar',
  );
}

Future<bool> ensureShiftCanClose(BuildContext context, WidgetRef ref) async {
  if (!await ensureConnection(context, ref) || !context.mounted) return false;
  return ensureSalesSent(context, ref);
}

Future<void> _showNotice(BuildContext context, String title, String message) {
  return showCascaModal<void>(
    context: context,
    size: CascaModalSize.sm,
    builder: (modalContext) => CascaModal(
      title: title,
      actions: [
        CascaButton(
          label: 'Entendido',
          onPressed: () => Navigator.of(modalContext).pop(),
        ),
      ],
      child: Text(message, style: Theme.of(modalContext).textTheme.bodyMedium),
    ),
  );
}
