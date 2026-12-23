import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../customers/application/customers_provider.dart';
import '../data/admin_tools_repository.dart';

const _reasonLabels = {
  'exact_mobile': 'Same mobile number',
  'similar_name': 'Similar name, same city',
  'nearby': 'Premises within 50 m',
};

/// Possible duplicate customers for an administrator to merge. Merging moves every visit,
/// follow-up, invoice, payment and complaint to the record kept, and archives the other.
class DuplicatesScreen extends ConsumerWidget {
  const DuplicatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(duplicateGroupsProvider);

    Future<void> merge(Map<String, dynamic> keep, Map<String, dynamic> drop) async {
      final ok = await confirmFsAction(
        context,
        title: 'Merge into ${keep['company_name']}?',
        message:
            '"${drop['company_name']}" will be archived and all of its visits, follow-ups, '
            'invoices, payments and complaints moved to "${keep['company_name']}". '
            'This is recorded in the audit trail and cannot be undone from the app.',
        confirmLabel: 'Merge',
        destructive: true,
      );
      if (!ok) return;
      try {
        await ref
            .read(adminToolsRepositoryProvider)
            .merge(drop['id'].toString(), keep['id'].toString());
        ref.invalidate(duplicateGroupsProvider);
        ref.invalidate(customersListProvider);
        if (context.mounted) {
          showFsSnackBar(context, 'Customers merged', kind: FsSnackKind.success);
        }
      } catch (e) {
        if (context.mounted) showFsError(context, e);
      }
    }

    return MainShellLayout(
      title: 'Duplicate Customers',
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(duplicateGroupsProvider);
          await ref.read(duplicateGroupsProvider.future);
        },
        child: FsAsyncView<List<(String, List<Map<String, dynamic>>)>>(
          value: async,
          what: 'possible duplicates',
          onRetry: () => ref.invalidate(duplicateGroupsProvider),
          isEmpty: (l) => l.isEmpty,
          empty: const FsScrollableFill(
            child: FsEmptyState(
              icon: Icons.done_all,
              title: 'No likely duplicates',
              message: 'Customers with the same number, a similar name or the same premises '
                  'show up here.',
            ),
          ),
          data: (groups) => ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: fsListPadding(context),
            itemCount: groups.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, i) {
              final (reason, customers) = groups[i];
              return FsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FsStatusBadge(
                      label: _reasonLabels[reason] ?? FsStatusBadge.humanize(reason),
                      tone: reason == 'exact_mobile' ? FsTone.danger : FsTone.warning,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final c in customers)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(c['company_name']?.toString() ?? ''),
                        subtitle: Text(
                          '${c['contact_person'] ?? ''} • ${c['mobile'] ?? ''} • '
                          '${c['location'] ?? ''}, ${c['city'] ?? ''}',
                          style: AppTextStyles.bodySecondary,
                        ),
                        trailing: customers.length == 2
                            ? TextButton(
                                onPressed: () => merge(
                                  c,
                                  customers.firstWhere((o) => o['id'] != c['id']),
                                ),
                                child: const Text('Keep this'),
                              )
                            : null,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
