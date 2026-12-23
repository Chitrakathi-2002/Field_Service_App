import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../../routing/app_router.dart';
import '../../auth/data/auth_models.dart';
import '../data/alert_repository.dart';

/// Performance alerts. Supervisors acknowledge them with a note; an alert closes itself when
/// the numbers recover, and unanswered ones are escalated to administrators.
class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  bool _activeOnly = true;

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).value?.role ?? UserRole.fieldSalesExecutive;
    final canAcknowledge = role != UserRole.fieldSalesExecutive;
    final async = ref.watch(alertsProvider(_activeOnly));
    final day = DateFormat('d MMM');

    return MainShellLayout(
      title: 'Performance Alerts',
      body: Column(
        children: [
          FsListToolbar(
            filters: FsFilterChips<bool>(
              options: const [(true, 'Active'), (false, 'All')],
              selected: _activeOnly,
              onSelected: (v) => setState(() => _activeOnly = v),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(alertsProvider(_activeOnly));
                await ref.read(alertsProvider(_activeOnly).future);
              },
              child: FsAsyncView<List<PerformanceAlert>>(
                value: async,
                what: 'alerts',
                onRetry: () => ref.invalidate(alertsProvider(_activeOnly)),
                isEmpty: (l) => l.isEmpty,
                empty: const FsScrollableFill(
                  child: FsEmptyState(
                    icon: Icons.verified_outlined,
                    title: 'No alerts',
                    message: 'Alerts appear when visits, revenue, follow-ups or check-ins slip.',
                  ),
                ),
                data: (alerts) => ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: fsListPadding(context),
                  itemCount: alerts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, i) {
                    final a = alerts[i];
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
                                      alertRuleLabels[a.ruleKey] ??
                                          FsStatusBadge.humanize(a.ruleKey),
                                      style: AppTextStyles.titleSmall,
                                    ),
                                    Text(
                                      '${a.userName} • ${day.format(a.periodStart)} – '
                                      '${day.format(a.periodEnd)}',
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
                                  AppRoutes.locationHistoryFor(
                                    userId: a.userId,
                                    day: a.periodEnd,
                                  ),
                                ),
                                icon: const Icon(Icons.timeline, size: 18),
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
        content: TextField(
          controller: note,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'What will be done? (optional)',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Acknowledge')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(alertRepositoryProvider).acknowledge(a.id, note.text.trim());
      ref.invalidate(alertsProvider(true));
      ref.invalidate(alertsProvider(false));
    } catch (e) {
      if (mounted) showFsError(context, e);
    }
  }
}
