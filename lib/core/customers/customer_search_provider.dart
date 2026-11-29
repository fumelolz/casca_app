import 'package:casca_app/core/customers/customer_model.dart';
import 'package:casca_app/core/customers/customer_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const int _searchPageSize = 10;
const Duration customerSearchDelay = Duration(milliseconds: 300);

final customerSearchProvider = FutureProvider.autoDispose
    .family<List<CustomerModel>, String>(retry: (_, _) => null, (
      ref,
      term,
    ) async {
      var cancelled = false;
      ref.onDispose(() => cancelled = true);
      if (term.isNotEmpty) await Future<void>.delayed(customerSearchDelay);
      if (cancelled) return const [];

      final page = await ref
          .read(customerRepositoryProvider)
          .getCustomers(search: term, page: 1, pageSize: _searchPageSize);
      return page.items;
    });
