import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/customer_models.dart';
import '../data/customer_repository.dart';

final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => CustomerRepository(apiClient: ref.watch(apiClientProvider)),
);

final customersListProvider = FutureProvider.autoDispose<List<CustomerModel>>((ref) async {
  return ref.read(customerRepositoryProvider).listCustomers();
});

final customerByIdProvider = FutureProvider.autoDispose.family<CustomerModel, String>((ref, id) {
  return ref.read(customerRepositoryProvider).getCustomer(id);
});
