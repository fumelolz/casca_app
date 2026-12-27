import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SaleReferrerController extends Notifier<ReferrerModel?> {
  @override
  ReferrerModel? build() {
    ref.watch(
      authControllerProvider.select(
        (s) => (s.session?.account.id, s.session?.activeStore.id),
      ),
    );
    return null;
  }

  void select(ReferrerModel? referrer) => state = referrer;
}

final saleReferrerProvider =
    NotifierProvider<SaleReferrerController, ReferrerModel?>(
      SaleReferrerController.new,
    );
