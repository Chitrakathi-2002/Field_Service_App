import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_elevation.dart';
import '../../../core/theme/app_icon_size.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/time/clock.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_info_row.dart';
import '../../../core/widgets/fs_live_refresh.dart';
import '../../../core/widgets/fs_loader.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_stat_tile.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../../routing/app_routes.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../../tracking/presentation/attendance_card.dart';
import '../../work_reports/data/work_report_repository.dart';
import '../application/dashboard_provider.dart';
import '../data/dashboard_repository.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    if (user == null) {
      return const Scaffold(body: FsLoader());
    }

    final dashAsync = ref.watch(dashboardDataProvider);
    final size = ScreenSize.of(context);

    return MainShellLayout(
      maxContentWidth: ContentWidth.dashboard,
      body: FsLiveRefresh(
        onRefresh: () {
          ref.invalidate(dashboardDataProvider);
          ref.invalidate(workReportSummaryProvider);
        },
        child: RefreshIndicator(
          onRefresh: () {
            ref.invalidate(workReportSummaryProvider);
            return ref.refresh(dashboardDataProvider.future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(size.pagePadding),
            children: [
              _WelcomeBanner(user: user, scopeLabel: dashAsync.value?.scopeLabel),
              const SizedBox(height: AppSpacing.xl),
              if (user.role != UserRole.salesAdministrator) ...[
                const AttendanceCard(),
                const SizedBox(height: AppSpacing.xl),
              ],
              if (user.role != UserRole.fieldSalesExecutive) const _WorkReportsCard(),
              const FsSectionHeader('Overview'),
              dashAsync.when(
                skipLoadingOnRefresh: true,
                loading: () => const _MetricsGrid.loading(),
                error: (err, _) => FsCard(
                  child: FsErrorState(
                    title: "Couldn't load live metrics",
                    message: describeError(err),
                    onRetry: () => ref.invalidate(dashboardDataProvider),
                  ),
                ),
                data: (data) => data.metrics.isEmpty
                    ? const FsCard(
                        child: FsEmptyState(
                          icon: Icons.insights_outlined,
                          title: 'No metrics yet',
                          message: 'Figures appear here once your team starts recording activity.',
                        ),
                      )
                    : _MetricsGrid(metrics: data.metrics),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const FsSectionHeader('Quick actions'),
              _QuickActionsSection(role: user.role),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeBanner extends ConsumerWidget {
  final UserProfile user;
  final String? scopeLabel;

  const _WelcomeBanner({required this.user, this.scopeLabel});

  static String _greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final firstName = user.name.trim().split(RegExp(r'\s+')).first;
    final wide = !ScreenSize.of(context).isCompact;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: wide ? AppSpacing.xxl - 2 : AppSpacing.lg,
        vertical: wide ? AppSpacing.lg + 2 : AppSpacing.mdPlus,
      ),
      decoration: BoxDecoration(
        color: AppColors.heroSurface,
        gradient: AppColors.growthGradient,
        borderRadius: AppRadius.lgAll,
        boxShadow: AppShadows.medium,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xxs),
            decoration: BoxDecoration(color: AppColors.ringOnDark, shape: BoxShape.circle),
            child: FsAvatar(name: user.name, radius: wide ? 24 : 21),
          ),
          const SizedBox(width: AppSpacing.mdPlus),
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
                const SizedBox(height: AppSpacing.xsPlus),
                Wrap(
                  spacing: 6,
                  runSpacing: AppSpacing.xs,
                  children: [
                    FsOnDarkChip(user.role.displayName, solid: true),
                    if (scopeLabel != null && scopeLabel!.isNotEmpty) FsOnDarkChip(scopeLabel!),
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
                  DateFormats.weekday.format(now),
                  style: AppTextStyles.caption.copyWith(color: AppColors.textOnDarkMuted),
                ),
                Text(
                  DateFormats.day.format(now),
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.textLight,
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

/// How the last finished day went, for those who look at the reports. Not there until the first
/// reports exist, and the dashboard works without it.
class _WorkReportsCard extends ConsumerWidget {
  const _WorkReportsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(workReportSummaryProvider((day: null, teamId: null))).value;
    final day = summary?.day;
    if (summary == null || day == null) return const SizedBox.shrink();
    final attention = summary.withRating('needs_attention');
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: FsCard(
        onTap: () => context.push(AppRoutes.workReportsFor(day: day)),
        child: FsInfoRow(
          icon: Icons.assignment_ind_outlined,
          tone: attention > 0 ? FsTone.warning : FsTone.success,
          title: 'Work reports for ${DateFormats.dayMonth.format(day)}',
          subtitle:
              '${summary.total} ${summary.total == 1 ? 'executive' : 'executives'}, '
              '${attention == 0 ? 'all fine' : '$attention ${attention == 1 ? 'needs' : 'need'} attention'}',
          trailing: Icon(Icons.chevron_right, color: AppColors.textHint, size: AppIconSize.md),
        ),
      ),
    );
  }
}

/// Metric tiles in an even grid (2 columns on phones, up to 4 on tablets and desktop).
class _MetricsGrid extends StatelessWidget {
  final List<DashboardMetric> metrics;
  final bool loading;

  const _MetricsGrid({required this.metrics}) : loading = false;
  const _MetricsGrid.loading() : metrics = const [], loading = true;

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

  /// Tones rotate so neighbouring tiles are distinguishable; they carry no meaning.
  static const _tones = [FsTone.brand, FsTone.info, FsTone.teal, FsTone.warning];

  @override
  Widget build(BuildContext context) {
    final count = loading ? 4 : metrics.length;
    final screen = ScreenSize.of(context);
    final columns = screen.isCompact ? 2 : (count >= 4 ? 4 : count.clamp(1, 4));
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: 92,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
      ),
      itemBuilder: (context, index) {
        if (loading) return const FsStatTileSkeleton();
        final metric = metrics[index];
        return FsStatTile(
          icon: _icons[metric.key] ?? Icons.insights_outlined,
          value: metric.value,
          label: metric.label,
          tone: _tones[index % _tones.length],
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
    final List<({String title, String subtitle, IconData icon, String route})> actions =
        switch (role) {
          UserRole.salesAdministrator => const [
            (
              title: 'User & Role Management',
              subtitle: 'Approve access requests and manage roles',
              icon: Icons.manage_accounts,
              route: AppRoutes.users,
            ),
            (
              title: 'Team Management',
              subtitle: 'Create teams and assign members',
              icon: Icons.groups,
              route: AppRoutes.teams,
            ),
            (
              title: 'Customers',
              subtitle: 'Every customer across the organization',
              icon: Icons.storefront,
              route: AppRoutes.customers,
            ),
            (
              title: 'Lead Pipeline',
              subtitle: 'Monitor the pipeline across teams',
              icon: Icons.filter_alt,
              route: AppRoutes.leads,
            ),
            (
              title: 'Company Analytics',
              subtitle: 'Revenue, forecast, leaderboards and funnel',
              icon: Icons.insights,
              route: AppRoutes.analytics,
            ),
            (
              title: 'Sales Targets',
              subtitle: 'Set, split and track targets',
              icon: Icons.flag,
              route: AppRoutes.targets,
            ),
            (
              title: 'Live Map',
              subtitle: 'Where on-duty staff are now',
              icon: Icons.map,
              route: AppRoutes.liveMap,
            ),
            (
              title: 'Performance Alerts',
              subtitle: 'Escalated and open alerts',
              icon: Icons.notification_important,
              route: AppRoutes.alerts,
            ),
            (
              title: 'Duplicate Customers',
              subtitle: 'Review and merge likely duplicates',
              icon: Icons.merge_type,
              route: AppRoutes.duplicates,
            ),
            (
              title: 'Audit Trail',
              subtitle: 'Who changed what, and when',
              icon: Icons.history,
              route: AppRoutes.audit,
            ),
            (
              title: 'System Settings',
              subtitle: 'Rules, holidays and automation',
              icon: Icons.tune,
              route: AppRoutes.settings,
            ),
          ],
          UserRole.salesSupervisor => const [
            (
              title: 'My Sales Team',
              subtitle: 'Your executives and their status',
              icon: Icons.groups,
              route: AppRoutes.myTeam,
            ),
            (
              title: 'Team Customers',
              subtitle: 'Customers owned by your team',
              icon: Icons.storefront,
              route: AppRoutes.customers,
            ),
            (
              title: 'Team Visits',
              subtitle: 'Field visits logged by your team',
              icon: Icons.route,
              route: AppRoutes.visits,
            ),
            (
              title: 'Expense Approvals',
              subtitle: 'Review claims from your team',
              icon: Icons.request_quote,
              route: AppRoutes.expenses,
            ),
            (
              title: 'Team Analytics',
              subtitle: 'Leaderboard, forecast and activity',
              icon: Icons.insights,
              route: AppRoutes.analytics,
            ),
            (
              title: 'Team Targets',
              subtitle: 'Set and track your team\'s targets',
              icon: Icons.flag,
              route: AppRoutes.targets,
            ),
            (
              title: 'Live Map',
              subtitle: 'Where your team is now',
              icon: Icons.map,
              route: AppRoutes.liveMap,
            ),
            (
              title: 'Performance Alerts',
              subtitle: 'Alerts that need your note',
              icon: Icons.notification_important,
              route: AppRoutes.alerts,
            ),
            (
              title: 'Location History',
              subtitle: 'Any team member\'s route by day',
              icon: Icons.timeline,
              route: AppRoutes.locationHistory,
            ),
          ],
          UserRole.fieldSalesExecutive => const [
            (
              title: 'Assigned Customers',
              subtitle: 'View and manage your customers',
              icon: Icons.storefront,
              route: AppRoutes.customers,
            ),
            (
              title: 'Visit Plan',
              subtitle: 'Your logged and pending visits',
              icon: Icons.route,
              route: AppRoutes.visits,
            ),
            (
              title: 'Lead Pipeline',
              subtitle: 'Create leads and move them forward',
              icon: Icons.filter_alt,
              route: AppRoutes.leads,
            ),
            (
              title: 'My Team',
              subtitle: 'Your supervisor and teammates',
              icon: Icons.groups,
              route: AppRoutes.myTeam,
            ),
            (
              title: 'My Performance',
              subtitle: 'Your numbers, rank and forecast',
              icon: Icons.insights,
              route: AppRoutes.analytics,
            ),
            (
              title: 'My Targets',
              subtitle: 'Progress against this month\'s targets',
              icon: Icons.flag,
              route: AppRoutes.targets,
            ),
          ],
        };

    final columns = ScreenSize.of(context).isCompact ? 1 : 2;
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: 76,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
      ),
      children: [
        for (final item in actions)
          FsCard(
            shadow: AppShadows.none,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mdPlus),
            onTap: () => context.go(item.route),
            child: Row(
              children: [
                FsIconBadge(icon: item.icon),
                const SizedBox(width: AppSpacing.md),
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
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        item.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: AppColors.textHint, size: AppIconSize.md),
              ],
            ),
          ),
      ],
    );
  }
}
