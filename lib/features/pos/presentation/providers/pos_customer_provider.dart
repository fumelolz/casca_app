import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/customers/customer_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


class SaleCustomerController extends Notifier<CustomerModel?> {
  @override
  CustomerModel? build() {
    ref.watch(
      authControllerProvider.select(
        (s) => (s.session?.account.id, s.session?.activeStore.id),
      ),
    );
    return null;
  }

  void select(CustomerModel? customer) => state = customer;
}

final saleCustomerProvider =
    NotifierProvider<SaleCustomerController, CustomerModel?>(
      SaleCustomerController.new,
    );

