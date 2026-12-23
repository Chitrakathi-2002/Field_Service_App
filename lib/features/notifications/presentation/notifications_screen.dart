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
import '../data/notification_repository.dart';

IconData _iconFor(String category) => switch (category) {
  'follow_ups' => Icons.event_available_outlined,
  'attendance' => Icons.badge_outlined,
  'targets' => Icons.flag_outlined,
  'leads' => Icons.local_fire_department_outlined,
  'visits' => Icons.storefront_outlined,
  'expenses' => Icons.request_quote_outlined,
  'invoices' => Icons.receipt_long_outlined,
  'alerts' => Icons.warning_amber_outlined,
  _ => Icons.notifications_none,
};

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inbox = ref.watch(notificationInboxProvider);
    final fmt = DateFormat('d MMM, h:mm a');

    Future<void> refresh() async {
      ref.invalidate(unreadNotificationCountProvider);
      ref.invalidate(notificationInboxProvider);
      await ref.read(notificationInboxProvider.future);
    }

    return MainShellLayout(
      title: 'Notifications',
      actions: [
        IconButton(
          tooltip: 'Notification settings',
          icon: const Icon(Icons.tune),
          onPressed: () => _showPreferences(context),
        ),
        TextButton(
          onPressed: () async {
            try {
              await ref.read(notificationRepositoryProvider).markAllRead();
              await refresh();
            } catch (e) {
              if (context.mounted) showFsError(context, e);
            }
          },
          child: const Text('Mark all read'),
        ),
      ],
      body: RefreshIndicator(
        onRefresh: refresh,
        child: FsAsyncView<NotificationPage>(
          value: inbox,
          what: 'notifications',
          onRetry: () => ref.invalidate(notificationInboxProvider),
          isEmpty: (p) => p.items.isEmpty,
          empty: const FsScrollableFill(
            child: FsEmptyState(
              icon: Icons.notifications_none,
              title: 'You are all caught up',
              message: 'Reminders, alerts and approvals will appear here.',
            ),
          ),
          data: (page) => ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: fsListPadding(context),
            itemCount: page.items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, i) {
              final n = page.items[i];
              final tone = n.priority == 'urgent' ? FsTone.danger : FsTone.teal;
              return FsCard(
                onTap: () async {
                  if (n.unread) {
                    try {
                      await ref.read(notificationRepositoryProvider).markRead(n.id);
                    } catch (_) {
                      // Opening the target matters more than the read flag.
                    }
                    ref.invalidate(notificationInboxProvider);
                    ref.invalidate(unreadNotificationCountProvider);
                  }
                  if (n.route != null && context.mounted) context.push(n.route!);
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FsIconBadge(icon: _iconFor(n.category), tone: n.unread ? tone : FsTone.neutral),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            n.title,
                            style: n.unread
                                ? AppTextStyles.titleSmall
                                : AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(n.body, style: AppTextStyles.bodySecondary),
                          if (n.createdAt != null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(fmt.format(n.createdAt!), style: AppTextStyles.caption),
                          ],
                        ],
                      ),
                    ),
                    if (n.unread)
                      const Padding(
                        padding: EdgeInsets.only(left: AppSpacing.sm),
                        child: FsStatusBadge(label: 'New', tone: FsTone.info),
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

  void _showPreferences(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _PreferencesSheet(),
    );
  }
}

class _PreferencesSheet extends ConsumerWidget {
  const _PreferencesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(notificationPreferencesProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
        child: FsAsyncView<Map<String, bool>>(
          value: prefs,
          what: 'notification settings',
          onRetry: () => ref.invalidate(notificationPreferencesProvider),
          data: (muted) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Push notifications', style: AppTextStyles.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Muted categories still appear in your inbox. Quiet hours are set by your '
                'administrator.',
                style: AppTextStyles.bodySecondary,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final entry in notificationCategoryLabels.entries)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.value, style: AppTextStyles.body),
                  value: !(muted[entry.key] ?? false),
                  onChanged: (on) async {
                    try {
                      await ref
                          .read(notificationRepositoryProvider)
                          .setMuted({entry.key: !on});
                      ref.invalidate(notificationPreferencesProvider);
                    } catch (e) {
                      if (context.mounted) showFsError(context, e);
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
