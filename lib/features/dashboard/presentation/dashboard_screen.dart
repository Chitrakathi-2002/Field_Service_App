import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../application/dashboard_provider.dart';
import '../data/dashboard_repository.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final dashAsync = ref.watch(dashboardDataProvider);

    return MainShellLayout(
      currentNavIndex: 0,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(dashboardDataProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _WelcomeBanner(user: user, scopeLabel: dashAsync.value?.scopeLabel),
            const SizedBox(height: 16),
            dashAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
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
                        'Unable to load live metrics.',
                        style: AppTextStyles.body.copyWith(color: AppColors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(dashboardDataProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (data) => _MetricsGrid(metrics: data.metrics),
            ),
            const SizedBox(height: 20),
            Text('Quick Actions', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            _QuickActionsSection(role: user.role),
          ],
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  final UserProfile user;
  final String? scopeLabel;

  const _WelcomeBanner({required this.user, this.scopeLabel});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.growthGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          FsAvatar(name: user.name, radius: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, ${user.name}',
                  style: AppTextStyles.titleMedium.copyWith(color: AppColors.textLight),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        user.role.displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (scopeLabel != null && scopeLabel!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          scopeLabel!,
                          style: const TextStyle(color: Colors.white, fontSize: 11),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  final List<DashboardMetric> metrics;

  const _MetricsGrid({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.7,
      ),
      itemBuilder: (context, index) {
        final metric = metrics[index];
        return FsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                metric.value,
                style: AppTextStyles.titleLarge.copyWith(color: AppColors.primary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(metric.label, style: AppTextStyles.bodySecondary, maxLines: 1),
            ],
          ),
        );
      },
    );
  }
}

class _QuickActionsSection extends StatelessWidget {
  final UserRole role;

  const _QuickActionsSection({required this.role});

  @override
  Widget build(BuildContext context) {
    final List<({String title, String subtitle, IconData icon, String? route})> actions =
        switch (role) {
      UserRole.salesAdministrator => const [
          (
            title: 'User & Role Management',
            subtitle: 'Provision supervisors & field executives',
            icon: Icons.manage_accounts,
            route: '/users',
          ),
          (
            title: 'Team Management',
            subtitle: 'Create teams & assign members',
            icon: Icons.groups,
            route: '/teams',
          ),
          (
            title: 'Customers',
            subtitle: 'View & manage organization customers',
            icon: Icons.people,
            route: '/customers',
          ),
          (
            title: 'Lead Pipeline',
            subtitle: 'Monitor sales pipeline across teams',
            icon: Icons.filter_alt,
            route: '/leads',
          ),
        ],
      UserRole.salesSupervisor => const [
          (
            title: 'My Sales Team',
            subtitle: 'View assigned executives & status',
            icon: Icons.groups,
            route: '/my-team',
          ),
          (
            title: 'Team Customers',
            subtitle: 'View customers assigned to your team',
            icon: Icons.people,
            route: '/customers',
          ),
          (
            title: 'Team Visits',
            subtitle: 'Monitor daily field visits',
            icon: Icons.explore,
            route: '/visits',
          ),
          (
            title: 'Team Leads',
            subtitle: 'Track team lead pipeline',
            icon: Icons.filter_alt,
            route: '/leads',
          ),
        ],
      UserRole.fieldSalesExecutive => const [
          (
            title: 'Assigned Customers',
            subtitle: 'View & manage your customers',
            icon: Icons.people,
            route: '/customers',
          ),
          (
            title: 'Visit Plan',
            subtitle: 'View & complete customer visits',
            icon: Icons.explore,
            route: '/visits',
          ),
          (
            title: 'Lead Pipeline',
            subtitle: 'Create & update lead stages',
            icon: Icons.filter_alt,
            route: '/leads',
          ),
          (
            title: 'My Team',
            subtitle: 'View supervisor & team details',
            icon: Icons.groups,
            route: '/my-team',
          ),
        ],
    };

    return Column(
      children: actions
          .map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: item.route != null ? () => context.go(item.route!) : null,
                child: FsCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.accentLight,
                        child: Icon(item.icon, color: AppColors.accentDark),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title, style: AppTextStyles.titleSmall),
                            const SizedBox(height: 2),
                            Text(item.subtitle, style: AppTextStyles.bodySecondary),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
