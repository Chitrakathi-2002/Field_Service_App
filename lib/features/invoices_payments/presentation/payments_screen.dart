import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/billing_repository.dart';

class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsAsync = ref.watch(paymentsListProvider);

    return MainShellLayout(
      title: 'Payments',
      currentNavIndex: 0,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(paymentsListProvider.future),
        child: paymentsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Text(
              err is ApiException ? err.message : 'Failed to load payments',
              style: AppTextStyles.body.copyWith(color: AppColors.error),
            ),
          ),
          data: (payments) {
            if (payments.isEmpty) {
              return const Center(child: Text('No payments found.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: payments.length,
              itemBuilder: (context, index) {
                final pay = payments[index];
                final isCollected = pay.status == 'collected';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FsCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '₹${pay.dueAmount.toStringAsFixed(2)}',
                                style: AppTextStyles.titleMedium,
                              ),
                              Text(
                                '${pay.paymentTerms} • Due: ${pay.dueDate}',
                                style: AppTextStyles.bodySecondary,
                              ),
                            ],
                          ),
                        ),
                        if (isCollected)
                          const Chip(
                            label: Text('COLLECTED'),
                            backgroundColor: AppColors.successLight,
                          )
                        else
                          ElevatedButton(
                            onPressed: () async {
                              await ref
                                  .read(billingRepositoryProvider)
                                  .collectPayment(pay.id, pay.dueAmount);
                              ref.invalidate(paymentsListProvider);
                            },
                            child: const Text('Collect'),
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
