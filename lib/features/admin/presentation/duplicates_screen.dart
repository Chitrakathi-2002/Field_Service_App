import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paging.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_paged_list.dart';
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
class DuplicatesScreen extends ConsumerStatefulWidget {
  const DuplicatesScreen({super.key});

  @override
  ConsumerState<DuplicatesScreen> createState() => _DuplicatesScreenState();
}

class _DuplicatesScreenState extends ConsumerState<DuplicatesScreen> {
  PageQuery _query = const PageQuery();

  void _show(PageQuery query) => setState(() => _query = query);

  Future<void> _merge(Map<String, dynamic> keep, Map<String, dynamic> drop) async {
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
    if (!ok || !mounted) return;
    try {
      await ref
          .read(adminToolsRepositoryProvider)
          .merge(drop['id'].toString(), keep['id'].toString());
      ref.invalidate(duplicateGroupsProvider);
      ref.invalidate(customersListProvider);
      if (mounted) {
        showFsSnackBar(context, 'Customers merged', kind: FsSnackKind.success);
      }
    } catch (e) {
      if (mounted) showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainShellLayout(
      title: 'Duplicate Customers',
      body: FsPagedList<DuplicateGroup>(
        provider: duplicateGroupsProvider,
        query: _query,
        onQuery: _show,
        what: 'possible duplicates',
        empty: const FsEmptyState(
          icon: Icons.done_all,
          title: 'No likely duplicates',
          message:
              'Customers with the same number, a similar name or the same premises '
              'show up here.',
        ),
        itemBuilder: (group) => FsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FsStatusBadge(
                label: _reasonLabels[group.reason] ?? FsStatusBadge.humanize(group.reason),
                tone: group.reason == 'exact_mobile' ? FsTone.danger : FsTone.warning,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final c in group.customers)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(c['company_name']?.toString() ?? ''),
                  subtitle: Text(
                    '${c['contact_person'] ?? ''} • ${c['mobile'] ?? ''} • '
                    '${c['location'] ?? ''}, ${c['city'] ?? ''}',
                    style: AppTextStyles.bodySecondary,
                  ),
                  trailing: group.customers.length == 2
                      ? TextButton(
                          onPressed: () =>
                              _merge(c, group.customers.firstWhere((o) => o['id'] != c['id'])),
                          child: const Text('Keep this'),
                        )
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
