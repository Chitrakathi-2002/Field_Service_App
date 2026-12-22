import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/layout/breakpoints.dart';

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

    final size = ScreenSize.of(context);

    return MainShellLayout(
      currentNavIndex: 0,
      maxContentWidth: ContentWidth.dashboard,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(dashboardDataProvider.future),
        child: ListView(
          padding: EdgeInsets.all(size.pagePadding),
          children: [
            _WelcomeBanner(user: user, scopeLabel: dashAsync.value?.scopeLabel),
            const SizedBox(height: 20),
            const _SectionTitle('Overview'),
            const SizedBox(height: 10),
            dashAsync.when(
              loading: () => const _MetricsGrid.loading(),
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
            const SizedBox(height: 24),
            const _SectionTitle('Quick actions'),
            const SizedBox(height: 10),
            _QuickActionsSection(role: user.role),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(text, style: AppTextStyles.titleMedium);
}

class _WelcomeBanner extends StatelessWidget {
  final UserProfile user;
  final String? scopeLabel;

  const _WelcomeBanner({required this.user, this.scopeLabel});

  static String _greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final firstName = user.name.trim().split(RegExp(r'\s+')).first;
    final wide = !ScreenSize.of(context).isCompact;

    Widget chip(String text, {bool solid = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: solid ? Colors.white.withValues(alpha: 0.18) : Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
      ),
    );

    return Container(
      padding: EdgeInsets.symmetric(horizontal: wide ? 22 : 16, vertical: wide ? 18 : 14),
      decoration: BoxDecoration(
        gradient: AppColors.growthGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
            child: FsAvatar(name: user.name, radius: wide ? 24 : 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_greeting(now)}, $firstName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.textLight,
                    fontSize: wide ? 18 : 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    chip(user.role.displayName, solid: true),
                    if (scopeLabel != null && scopeLabel!.isNotEmpty) chip(scopeLabel!),
                  ],
                ),
              ],
            ),
          ),
          if (wide)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  DateFormat('EEEE').format(now),
                  style: const TextStyle(color: AppColors.textOnDarkMuted, fontSize: 12),
                ),
                Text(
                  DateFormat('d MMM yyyy').format(now),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Compact metric tiles. Tiles have a fixed height and a capped width, so a desktop shows
/// more tiles per row rather than bigger tiles.
class _MetricsGrid extends StatelessWidget {
  final List<DashboardMetric> metrics;
  final bool loading;

  const _MetricsGrid({required this.metrics}) : loading = false;
  const _MetricsGrid.loading() : metrics = const [], loading = true;

  static const _delegate = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 200,
    mainAxisExtent: 92,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
  );

  static const _icons = <String, IconData>{
    'total_users': Icons.people_alt_outlined,
    'total_teams': Icons.groups_outlined,
    'team_members': Icons.groups_outlined,
    'total_customers': Icons.storefront_outlined,
    'team_customers': Icons.storefront_outlined,
    'my_customers': Icons.storefront_outlined,
    'active_leads': Icons.trending_up_rounded,
    'my_leads': Icons.trending_up_rounded,
    'todays_visits': Icons.route_outlined,
    'region': Icons.map_outlined,
  };

  static const _tints = [
    (AppColors.accentDark, AppColors.accentLight),
    (AppColors.info, AppColors.infoLight),
    (AppColors.teal, Color(0xFFE0F2F4)),
    (Color(0xFFB45309), AppColors.warningLight),
  ];

  @override
  Widget build(BuildContext context) {
    final count = loading ? 4 : metrics.length;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      gridDelegate: _delegate,
      itemBuilder: (context, index) {
        if (loading) {
          return const FsCard(
            padding: EdgeInsets.all(14),
            elevation: 1,
            child: Center(child: LinearProgressIndicator(minHeight: 2)),
          );
        }
        final metric = metrics[index];
        final (fg, bg) = _tints[index % _tints.length];
        return FsCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          elevation: 1,
          border: Border.all(color: AppColors.borderLight),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                child: Icon(_icons[metric.key] ?? Icons.insights_outlined, color: fg, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      metric.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleLarge.copyWith(fontSize: 22, height: 1.1),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metric.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySecondary.copyWith(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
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

    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 420,
        mainAxisExtent: 76,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
      ),
      children: [
        for (final item in actions)
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: item.route != null ? () => context.go(item.route!) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.accentLight,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(item.icon, color: AppColors.accentDark, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySecondary.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.textHint, size: 20),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
