import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';

import '../../../core/errors/api_exception.dart';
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
            onPressed: () => context.push(AppRoutes.editCustomer(customer.id), extra: customer),
          ),
          IconButton(
            icon: const Icon(Icons.archive_outlined),
            tooltip: 'Archive',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Archive Customer'),
                  content: Text(
                    'Archive ${customer.companyName}? It will be hidden from active lists. '
                    'Visits, invoices and history are kept.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Archive', style: TextStyle(color: AppColors.error)),
                    ),
                  ],
                ),
              );
              if (confirm != true) return;
              try {
                final message = await ref
                    .read(customerRepositoryProvider)
                    .deleteCustomer(customer.id);
                ref.invalidate(customersListProvider);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
                Navigator.pop(context);
              } on ApiException catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
                );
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
            onPressed: () => context.push(AppRoutes.logVisit(customer.id), extra: customer),
          ),
        ],
      ),
    );
  }
}
