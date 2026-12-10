import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/billing_repository.dart';

class InvoicesListScreen extends ConsumerWidget {
  const InvoicesListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(invoicesListProvider);

    return MainShellLayout(
      title: 'Invoices',
      currentNavIndex: 0,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(invoicesListProvider.future),
        child: invoicesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Text(
              err is ApiException ? err.message : 'Failed to load invoices',
              style: AppTextStyles.body.copyWith(color: AppColors.error),
            ),
          ),
          data: (invoices) {
            if (invoices.isEmpty) {
              return const Center(child: Text('No invoices found.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: invoices.length,
              itemBuilder: (context, index) {
                final inv = invoices[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FsCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.infoLight,
                        child: Icon(Icons.receipt_long, color: AppColors.info),
                      ),
                      title: Text(inv.invoiceNumber, style: AppTextStyles.titleSmall),
                      subtitle: Text(inv.invoiceDate, style: AppTextStyles.bodySecondary),
                      trailing: Text(
                        '₹${inv.totalAmount.toStringAsFixed(2)}',
                        style: AppTextStyles.titleSmall.copyWith(color: AppColors.primary),
                      ),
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
