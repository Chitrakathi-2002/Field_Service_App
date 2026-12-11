import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../application/customers_provider.dart';

class MyCustomersScreen extends ConsumerWidget {
  const MyCustomersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customersAsync = ref.watch(myCustomersProvider);

    return MainShellLayout(
      title: 'My Customers',
      currentNavIndex: 1,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/executive/customers/add'),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Customer'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myCustomersProvider.future),
        child: customersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  err is ApiException ? err.message : 'Failed to load customers',
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(myCustomersProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (customers) {
            if (customers.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 48),
                  Icon(Icons.people_outline, size: 56, color: AppColors.textSecondary),
                  SizedBox(height: 12),
                  Text(
                    'You have not added any customers yet. Tap Add Customer to get started.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body,
                  ),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: customers.length,
              itemBuilder: (context, index) {
                final c = customers[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FsCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FsAvatar(name: c.customerName, radius: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.customerName, style: AppTextStyles.titleSmall),
                              const SizedBox(height: 2),
                              Text(c.mobileNumber, style: AppTextStyles.bodySecondary),
                              if (c.email != null && c.email!.isNotEmpty)
                                Text(c.email!, style: AppTextStyles.detailText),
                              if (c.address != null && c.address!.isNotEmpty)
                                Text(c.address!, style: AppTextStyles.detailText),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
