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

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final dashAsync = ref.watch(adminDashboardProvider);

    return MainShellLayout(
      title: 'Administrator Dashboard',
      currentNavIndex: 0,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(adminDashboardProvider.future),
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
                  FsAvatar(name: user?.fullName ?? 'Admin', radius: 24),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${user?.fullName ?? 'Administrator'}',
                          style: AppTextStyles.titleMedium.copyWith(color: AppColors.textLight),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sales Administrator • Organization Overview',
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
                        err is ApiException ? err.message : 'Unable to load dashboard statistics.',
                        style: AppTextStyles.body.copyWith(color: AppColors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(adminDashboardProvider),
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
                  _StatCard(
                    label: 'Total Sales Supervisors',
                    value: stats.totalSupervisors.toString(),
                    icon: Icons.supervisor_account_outlined,
                    color: AppColors.primary,
                  ),
                  _StatCard(
                    label: 'Total Field Executives',
                    value: stats.totalExecutives.toString(),
                    icon: Icons.badge_outlined,
                    color: AppColors.teal,
                  ),
                  _StatCard(
                    label: 'Total Customers',
                    value: stats.totalCustomers.toString(),
                    icon: Icons.people_outline,
                    color: AppColors.accentDark,
                  ),
                  _StatCard(
                    label: 'Assigned Executives',
                    value: stats.assignedExecutives.toString(),
                    icon: Icons.check_circle_outline,
                    color: AppColors.success,
                  ),
                  _StatCard(
                    label: 'Unassigned Executives',
                    value: stats.unassignedExecutives.toString(),
                    icon: Icons.pending_actions_outlined,
                    color: AppColors.warning,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('Team & Role Management', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.supervisor_account_outlined,
              title: 'Sales Supervisors',
              subtitle: 'View supervisors, team sizes & team customer counts',
              onTap: () => context.go('/admin/supervisors'),
            ),
            const SizedBox(height: 10),
            _ActionTile(
              icon: Icons.badge_outlined,
              title: 'Field Sales Executives',
              subtitle: 'View executives, supervisor assignments & customers added',
              onTap: () => context.go('/admin/executives'),
            ),
            const SizedBox(height: 10),
            _ActionTile(
              icon: Icons.assignment_ind_outlined,
              title: 'Assign Supervisor',
              subtitle: 'Assign or reassign an executive to a sales supervisor',
              onTap: () => context.go('/admin/assign-supervisor'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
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
              Text(
                value,
                style: AppTextStyles.titleLarge.copyWith(color: color),
              ),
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

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: FsCard(
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.accentLight,
              child: Icon(icon, color: AppColors.accentDark),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.titleSmall),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTextStyles.bodySecondary),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
