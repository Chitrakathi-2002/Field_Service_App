import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/network/paging.dart';
import '../../../core/theme/app_icon_size.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_dialog.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../../routing/app_routes.dart';
import '../../auth/data/auth_models.dart';
import '../data/alert_repository.dart';

/// Performance alerts. Supervisors acknowledge them with a note; an alert closes itself when
/// the numbers recover, and unanswered ones are escalated to administrators.
class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> with PagedListState {
  static const _active = PageQuery(filters: {'status': 'active'});

  @override
  PageQuery get initialQuery => _active;

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).value?.role ?? UserRole.fieldSalesExecutive;
    final canAcknowledge = role != UserRole.fieldSalesExecutive;
    final day = DateFormats.dayMonth;

    return MainShellLayout(
      title: 'Performance Alerts',
      body: Column(
        children: [
          FsListToolbar(
            filters: FsFilterChips<String>(
              options: const [
                ('active', 'Active'),
                ('open', 'Open'),
                ('acknowledged', 'Acknowledged'),
                ('resolved', 'Resolved'),
                ('all', 'All'),
              ],
              selected: query.filters['status']!,
              onSelected: (status) => showQuery(query.withFilters({'status': status})),
            ),
          ),
          Expanded(
            child: FsPagedList<PerformanceAlert>(
              provider: alertsProvider,
              query: query,
              onQuery: showQuery,
              unfiltered: _active,
              what: 'alerts',
              empty: const FsEmptyState(
                icon: Icons.verified_outlined,
                title: 'No alerts',
                message: 'Alerts appear when visits, revenue, follow-ups or check-ins slip.',
              ),
              itemBuilder: (a) {
                final tone = switch (a.status) {
                  'open' => a.escalated ? FsTone.danger : FsTone.warning,
                  'acknowledged' => FsTone.info,
                  _ => FsTone.success,
                };
                return FsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          FsIconBadge(icon: Icons.warning_amber_outlined, tone: tone),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  alertRuleLabels[a.ruleKey] ?? FsStatusBadge.humanize(a.ruleKey),
                                  style: AppTextStyles.titleSmall,
                                ),
                                Text(
                                  '${a.userName} • ${day.format(a.periodStart)}'
                                  '${a.periodEnd == a.periodStart ? '' : ' – ${day.format(a.periodEnd)}'}',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          FsStatusBadge(
                            label: a.escalated && a.isOpen
                                ? 'Escalated'
                                : FsStatusBadge.humanize(a.status),
                            tone: tone,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(a.message, style: AppTextStyles.body),
                      if (a.note != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text('Note: ${a.note}', style: AppTextStyles.bodySecondary),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          TextButton.icon(
                            onPressed: () => context.push(
                              AppRoutes.locationHistoryFor(userId: a.userId, day: a.periodEnd),
                            ),
                            icon: const Icon(Icons.timeline, size: AppIconSize.sm),
                            label: const Text('View day'),
                          ),
                          if (canAcknowledge && a.isOpen)
                            FilledButton.tonal(
                              onPressed: () => _acknowledge(a),
                              child: const Text('Acknowledge'),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _acknowledge(PerformanceAlert a) async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Acknowledge alert'),
        content: FsDialogForm(
          child: FsTextField(
            label: 'What will be done? (optional)',
            hint: 'Spoke to them, new route from Monday',
            controller: note,
            maxLines: 3,
          ),
        ),
        actions: [
          const FsDialogDismiss.cancel(result: false),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Acknowledge')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(alertRepositoryProvider).acknowledge(a.id, note.text.trim());
      ref.invalidate(alertsProvider);
    } catch (e) {
      if (mounted) showFsError(context, e);
    }
  }
}
