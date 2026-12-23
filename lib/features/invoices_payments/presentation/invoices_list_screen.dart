import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/billing_repository.dart';
import '../../../core/formatting/money.dart';

class InvoicesListScreen extends ConsumerWidget {
  const InvoicesListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(invoicesListProvider);

    return MainShellLayout(
      title: 'Invoices',
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(invoicesListProvider.future),
        child: FsAsyncView<List<InvoiceModel>>(
          value: invoicesAsync,
          what: 'invoices',
          onRetry: () => ref.invalidate(invoicesListProvider),
          isEmpty: (v) => v.isEmpty,
          empty: const FsEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No invoices yet',
            message: 'Invoices raised for your customers appear here.',
          ),
          data: (invoices) => ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: fsListPadding(context),
            itemCount: invoices.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final inv = invoices[index];
              return FsListCard(
                leading: const FsIconBadge(icon: Icons.receipt_long, tone: FsTone.info),
                title: inv.invoiceNumber,
                subtitle: inv.invoiceDate,
                trailing: Text(formatInr(inv.totalAmount), style: AppTextStyles.amount),
              );
            },
          ),
        ),
      ),
    );
  }
}
