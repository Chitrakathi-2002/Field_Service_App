import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/customer_models.dart';
import '../data/customer_repository.dart';

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepository(ref.watch(apiClientProvider));
});

final myCustomersProvider = FutureProvider.autoDispose<List<CustomerModel>>((ref) async {
  return ref.watch(customerRepositoryProvider).listMyCustomers();
});
