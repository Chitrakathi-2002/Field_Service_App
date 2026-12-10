import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../application/customers_provider.dart';
import '../data/customer_models.dart';

class CustomerProfileScreen extends ConsumerWidget {
  final CustomerModel customer;

  const CustomerProfileScreen({super.key, required this.customer});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(customer.companyName),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/customers/edit', extra: customer),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Customer'),
                  content: Text('Delete ${customer.companyName}?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete', style: TextStyle(color: AppColors.error)),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await ref.read(customerRepositoryProvider).deleteCustomer(customer.id);
                ref.invalidate(customersListProvider);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(customer.companyName, style: AppTextStyles.titleLarge),
                const SizedBox(height: 6),
                Text('Contact: ${customer.contactPerson}', style: AppTextStyles.body),
                Text('Mobile: ${customer.mobile}', style: AppTextStyles.bodySecondary),
                Text(
                  'Location: ${customer.location}, ${customer.city}',
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text(customer.segment.toUpperCase())),
                    Chip(
                      label: Text('Risk: ${customer.riskCategory.toUpperCase()}'),
                      backgroundColor: AppColors.warningLight,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FsButton(
            text: 'Log Customer Visit',
            icon: Icons.add_location_alt_outlined,
            onPressed: () => context.push('/visits/log', extra: customer),
          ),
        ],
      ),
    );
  }
}
