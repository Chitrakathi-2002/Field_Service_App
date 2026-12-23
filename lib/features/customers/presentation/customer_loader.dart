import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/fs_state_views.dart';
import '../application/customers_provider.dart';
import '../data/customer_models.dart';

/// Resolves a customer for ID-based routes.
///
/// When navigation already carries the model ([initial]) it is used straight away; on a deep
/// link or a web refresh the customer is fetched by [id], so the route never depends on
/// in-memory navigation state.
class CustomerLoader extends ConsumerWidget {
  final String id;
  final CustomerModel? initial;
  final Widget Function(CustomerModel customer) builder;

  const CustomerLoader({super.key, required this.id, required this.builder, this.initial});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (initial != null && initial!.id == id) return builder(initial!);

    final async = ref.watch(customerByIdProvider(id));
    return async.when(
      data: builder,
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Customer')),
        body: const FsSkeletonList(count: 3),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Customer')),
        body: FsScrollableFill(
          child: FsErrorState(
            title: "Couldn't load this customer",
            message: describeError(err),
            onRetry: () => ref.invalidate(customerByIdProvider(id)),
          ),
        ),
      ),
    );
  }
}
