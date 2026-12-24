import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paging.dart';
import '../../../core/providers/core_providers.dart';
import '../data/customer_models.dart';
import '../data/customer_repository.dart';

final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => CustomerRepository(apiClient: ref.watch(apiClientProvider)),
);

final customersListProvider = FutureProvider.autoDispose
    .family<PagedList<CustomerModel>, PageQuery>(
      (ref, query) => ref.read(customerRepositoryProvider).listCustomers(query),
    );

final customerByIdProvider = FutureProvider.autoDispose.family<CustomerModel, String>((ref, id) {
  return ref.read(customerRepositoryProvider).getCustomer(id);
});
