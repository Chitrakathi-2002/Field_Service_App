import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../data/report_repository.dart';
import 'report_download_dialog.dart';

const _icons = {
  'invoices': Icons.receipt_long,
  'outstanding': Icons.payments_outlined,
  'expenses': Icons.request_quote_outlined,
  'attendance': Icons.event_available_outlined,
};

/// Every report the signed-in person may download. The server decides the list.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isExecutive = ref.watch(authProvider).value?.role == UserRole.fieldSalesExecutive;
    return MainShellLayout(
      title: isExecutive ? 'My Reports' : 'Reports',
      body: FsAsyncView<List<ReportInfo>>(
        value: ref.watch(reportsProvider),
        what: 'reports',
        onRetry: () => ref.invalidate(reportsProvider),
        isEmpty: (reports) => reports.isEmpty,
        empty: const FsEmptyState(
          icon: Icons.summarize_outlined,
          title: 'No reports',
          message: 'Reports you can download appear here.',
        ),
        data: (reports) => ListView.separated(
          padding: fsListPadding(context),
          itemCount: reports.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (_, i) {
            final report = reports[i];
            return FsListCard(
              onTap: () => showReportDownload(context, report.key),
              leading: FsIconBadge(
                icon: _icons[report.key] ?? Icons.summarize_outlined,
                tone: FsTone.info,
              ),
              title: report.title,
              detail: report.description,
              trailing: const Icon(Icons.download, color: AppColors.textSecondary),
            );
          },
        ),
      ),
    );
  }
}
