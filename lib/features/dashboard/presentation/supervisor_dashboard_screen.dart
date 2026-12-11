import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/dashboard_provider.dart';

class SupervisorDashboardScreen extends ConsumerWidget {
  const SupervisorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final dashAsync = ref.watch(supervisorDashboardProvider);

    return MainShellLayout(
      title: 'Supervisor Dashboard',
      currentNavIndex: 0,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(supervisorDashboardProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppColors.growthGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: AppColors.shadow, blurRadius: 10, offset: Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  FsAvatar(name: user?.fullName ?? 'Supervisor', radius: 24),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${user?.fullName ?? 'Supervisor'}',
                          style: AppTextStyles.titleMedium.copyWith(color: AppColors.textLight),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sales Supervisor • My Team Overview',
                          style: AppTextStyles.bodySecondary.copyWith(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            dashAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => FsCard(
                border: Border.all(color: AppColors.errorLight),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        err is ApiException ? err.message : 'Unable to load supervisor dashboard.',
                        style: AppTextStyles.body.copyWith(color: AppColors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(supervisorDashboardProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (stats) => GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.3,
                children: [
                  _MetricTile(
                    label: 'Assigned Executives',
                    value: stats.totalAssignedExecutives.toString(),
                    icon: Icons.groups_outlined,
                    color: AppColors.primary,
                  ),
                  _MetricTile(
                    label: 'Team Customers Added',
                    value: stats.totalTeamCustomers.toString(),
                    icon: Icons.people_outline,
                    color: AppColors.accentDark,
                  ),
                  _MetricTile(
                    label: 'Active Team Members',
                    value: stats.activeTeamMembers.toString(),
                    icon: Icons.check_circle_outline,
                    color: AppColors.success,
                  ),
                  _MetricTile(
                    label: 'Inactive / Pending',
                    value: stats.inactiveOrPendingTeamMembers.toString(),
                    icon: Icons.pending_outlined,
                    color: AppColors.warning,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.go('/supervisor/my-team'),
              child: const FsCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.accentLight,
                      child: Icon(Icons.groups, color: AppColors.accentDark),
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('View My Team', style: AppTextStyles.titleSmall),
                          SizedBox(height: 2),
                          Text(
                            'See your assigned Field Sales Executives and customer counts',
                            style: AppTextStyles.bodySecondary,
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return FsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const Spacer(),
              Text(value, style: AppTextStyles.titleLarge.copyWith(color: color)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: AppTextStyles.bodySecondary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
