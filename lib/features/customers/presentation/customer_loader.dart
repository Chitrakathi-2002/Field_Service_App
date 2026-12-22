import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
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
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Customer')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 40),
                const SizedBox(height: 12),
                Text(
                  err is ApiException ? err.message : 'Unable to load this customer.',
                  style: AppTextStyles.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => ref.invalidate(customerByIdProvider(id)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
