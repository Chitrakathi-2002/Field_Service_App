import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../routing/app_routes.dart';
import '../data/notification_repository.dart';

/// App-bar bell with the unread count. Polls once a minute while visible; push delivery
/// (FCM) is not wired yet, so this keeps the badge honest in the meantime.
class NotificationBell extends ConsumerStatefulWidget {
  const NotificationBell({super.key});

  @override
  ConsumerState<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends ConsumerState<NotificationBell> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) ref.invalidate(unreadNotificationCountProvider);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = ref.watch(unreadNotificationCountProvider).value ?? 0;
    final label = count == 0 ? 'Notifications' : 'Notifications, $count unread';
    return IconButton(
      tooltip: label,
      onPressed: () async {
        await context.push(AppRoutes.notifications);
        ref.invalidate(unreadNotificationCountProvider);
      },
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppColors.error,
        label: Text(
          count > 99 ? '99+' : '$count',
          style: AppTextStyles.badge.copyWith(color: AppColors.white),
        ),
        child: const Icon(Icons.notifications_none),
      ),
    );
  }
}
