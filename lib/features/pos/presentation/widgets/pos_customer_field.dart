import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/customers/customer_model.dart';
import 'package:casca_app/core/customers/customer_picker_modal.dart';
import 'package:casca_app/core/customers/customer_rules.dart';
import 'package:casca_app/core/customers/customer_selector.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_customer_provider.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PosCustomerField extends ConsumerWidget {
  const PosCustomerField({super.key});

  Future<void> _choose(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(saleCustomerProvider.notifier);
    final customer = await showCascaModal<CustomerModel>(
      context: context,
      builder: (_) => const CustomerPickerModal(),
    );
    if (customer != null) controller.select(customer);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canView = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission('customer.view') ?? false,
      ),
    );
    if (!canView) return const SizedBox.shrink();

    final customer = ref.watch(saleCustomerProvider);

    return Padding(
      padding: const EdgeInsets.only(bottom: CascaSpacing.space3),
      child: CustomerSelector(
        name: customer == null ? null : customerName(customer),
        phone: customer?.phone,
        emptyLabel: 'Venta mostrador',
        onChoose: ref.watch(offlineModeProvider)
            ? null
            : () => _choose(context, ref),
        onClear: () => ref.read(saleCustomerProvider.notifier).select(null),
      ),
    );
  }
}
