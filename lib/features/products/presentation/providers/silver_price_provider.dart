import 'package:casca_app/features/products/data/product_repository.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final silverPriceProvider = FutureProvider.autoDispose<SilverPrice>(
  retry: (_, _) => null,
  (ref) => ref.watch(productRepositoryProvider).getSilverPrice(),
);
