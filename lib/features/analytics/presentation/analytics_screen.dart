import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/formatting/money.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/network/json.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_charts.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../data/analytics_repository.dart';

final _compactInr = NumberFormat.compactCurrency(locale: 'en_IN', symbol: '₹', decimalDigits: 1);

String inrShort(double v) => v.abs() < 1000 ? '₹${v.round()}' : _compactInr.format(v);

/// One screen, three audiences: an executive sees their own numbers and rank, a supervisor
/// their team (and each member), an administrator the company and every team.
class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  AnalyticsRange _range = AnalyticsRange.thisMonth;

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).value?.role ?? UserRole.fieldSalesExecutive;
    final isExec = role == UserRole.fieldSalesExecutive;
    final isAdmin = role == UserRole.salesAdministrator;

    Future<void> refresh() async {
      ref.invalidate(kpisProvider(_range));
      ref.invalidate(forecastProvider);
      ref.invalidate(trendProvider('revenue_invoiced'));
      ref.invalidate(funnelProvider);
      ref.invalidate(memberActivityProvider(_range));
      ref.invalidate(teamComparisonProvider(_range));
      ref.invalidate(ageingProvider);
      ref.invalidate(leaderboardProvider((_range, 'revenue_invoiced')));
    }

    return MainShellLayout(
      title: isExec ? 'My Performance' : (isAdmin ? 'Company Analytics' : 'Team Analytics'),
      maxContentWidth: ContentWidth.dashboard,
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: fsListPadding(context),
          children: [
            FsFilterChips<AnalyticsRange>(
              options: [for (final r in AnalyticsRange.values) (r, r.label)],
              selected: _range,
              padded: false,
              onSelected: (r) => setState(() => _range = r),
            ),
            const SizedBox(height: AppSpacing.lg),
            _KpiGrid(range: _range),
            const SizedBox(height: AppSpacing.xl),
            const _ForecastCard(),
            const SizedBox(height: AppSpacing.xl),
            const FsSectionHeader('Revenue, last 6 months'),
            const _TrendChart(metric: 'revenue_invoiced'),
            const SizedBox(height: AppSpacing.xl),
            _Leaderboard(range: _range, isExec: isExec),
            if (!isExec) ...[const SizedBox(height: AppSpacing.xl), _Members(range: _range)],
            if (isAdmin) ...[const SizedBox(height: AppSpacing.xl), _Teams(range: _range)],
            const SizedBox(height: AppSpacing.xl),
            const _Funnel(),
            const SizedBox(height: AppSpacing.xl),
            const _Ageing(),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------------- KPIs
class _KpiGrid extends ConsumerWidget {
  final AnalyticsRange range;

  const _KpiGrid({required this.range});

  static final _defs = <(String, String, IconData, String Function(double))>[
    ('revenue_invoiced', 'Revenue invoiced', Icons.receipt_long_outlined, inrShort),
    ('collections', 'Collections', Icons.payments_outlined, inrShort),
    ('visits', 'Visits', Icons.storefront_outlined, (v) => v.round().toString()),
    ('verified_pct', 'GPS-verified visits', Icons.verified_outlined, (v) => '${v.round()}%'),
    ('new_customers', 'New customers', Icons.person_add_alt, (v) => v.round().toString()),
    ('leads_won', 'Leads won', Icons.emoji_events_outlined, (v) => v.round().toString()),
    ('pipeline_value', 'Open pipeline', Icons.filter_alt_outlined, inrShort),
    (
      'followups_overdue',
      'Overdue follow-ups',
      Icons.event_busy_outlined,
      (v) => v.round().toString(),
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kpisProvider(range));
    final cols = ScreenSize.of(context).isCompact ? 2 : 4;
    return FsAsyncView<Kpis>(
      value: async,
      what: 'figures',
      onRetry: () => ref.invalidate(kpisProvider(range)),
      data: (k) => GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          // Room for a two-line label at any tile width, growing with the system text size.
          mainAxisExtent: AppSpacing.xxl + MediaQuery.textScalerOf(context).scale(92),
        ),
        children: [
          for (final (key, label, icon, fmt) in _defs)
            _KpiTile(
              icon: icon,
              label: label,
              value: fmt(k.current[key] ?? 0),
              change: k.changePct[key],
              // For overdue follow-ups, down is good.
              lowerIsBetter: key == 'followups_overdue',
            ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final double? change;
  final bool lowerIsBetter;

  const _KpiTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.change,
    this.lowerIsBetter = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = change;
    final good = c == null ? null : (lowerIsBetter ? c <= 0 : c >= 0);
    final tone = good == null ? FsTone.neutral : (good ? FsTone.success : FsTone.danger);
    final changeText = c == null
        ? 'no earlier data'
        : '${c >= 0 ? '▲' : '▼'} ${c.abs().toStringAsFixed(1)}% vs previous';
    return Semantics(
      container: true,
      label: '$label $value, $changeText',
      excludeSemantics: true,
      child: FsCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                FsIconBadge(icon: icon, tone: FsTone.teal, size: 30),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: AppTextStyles.metric),
            ),
            Text(
              changeText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: tone.foreground),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------------- forecast
class _ForecastCard extends ConsumerWidget {
  const _ForecastCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(forecastProvider);
    return FsCard(
      child: FsAsyncView<Forecast>(
        value: async,
        what: 'forecast',
        onRetry: () => ref.invalidate(forecastProvider),
        loading: const FsSkeletonBox(height: 120),
        data: (f) {
          if (!f.available) {
            return Row(
              children: [
                const FsIconBadge(icon: Icons.insights_outlined, tone: FsTone.neutral),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Revenue forecast', style: AppTextStyles.titleSmall),
                      Text(
                        f.reason ?? 'Not enough history yet.',
                        style: AppTextStyles.bodySecondary,
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
          final methods = f.methods.where((m) => m.available && m.value != null).toList();
          final top = methods.fold<double>(
            f.target ?? 0,
            (m, x) => (x.high ?? x.value!) > m ? (x.high ?? x.value!) : m,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const FsIconBadge(icon: Icons.insights_outlined, tone: FsTone.info),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text('Revenue forecast, this month', style: AppTextStyles.titleSmall),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Invoiced so far ${formatInr(f.actualToDate)}'
                '${f.target != null ? ' of a ${formatInr(f.target!)} target' : ''}.',
                style: AppTextStyles.bodySecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              for (final m in methods) ...[
                Row(
                  children: [
                    Expanded(child: Text(m.label, style: AppTextStyles.label)),
                    Text(inrShort(m.value!), style: AppTextStyles.titleSmall),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                _RangeBar(
                  low: (m.low ?? m.value!) / top,
                  high: (m.high ?? m.value!) / top,
                  point: m.value! / top,
                  target: f.target == null ? null : f.target! / top,
                ),
                Text(
                  'Likely between ${inrShort(m.low ?? m.value!)} and ${inrShort(m.high ?? m.value!)}. '
                  '${m.explanation ?? ''}',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              for (final m in f.methods.where((m) => !m.available))
                Text('${m.label}: ${m.reason ?? 'not available'}', style: AppTextStyles.caption),
            ],
          );
        },
      ),
    );
  }
}

/// P10–P90 band with the point estimate and (optionally) the target as a tick.
class _RangeBar extends StatelessWidget {
  final double low;
  final double high;
  final double point;
  final double? target;

  const _RangeBar({required this.low, required this.high, required this.point, this.target});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        double x(double f) => w * f.clamp(0, 1);
        return SizedBox(
          height: 18,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 6,
                child: Container(height: 6, color: FsTone.info.background),
              ),
              Positioned(
                left: x(low),
                width: (x(high) - x(low)).clamp(2, w),
                top: 4,
                child: Container(height: 10, color: FsTone.info.foreground.withValues(alpha: 0.35)),
              ),
              Positioned(
                left: x(point) - 5,
                top: 4,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: FsTone.info.foreground, shape: BoxShape.circle),
                ),
              ),
              if (target != null)
                Positioned(
                  left: x(target!) - 1,
                  top: 0,
                  bottom: 0,
                  child: Tooltip(
                    message: 'Target',
                    child: Container(width: 2, color: FsTone.success.foreground),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------------- trend
class _TrendChart extends ConsumerWidget {
  final String metric;

  const _TrendChart({required this.metric});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trendProvider(metric));
    final month = DateFormat('MMM');
    return FsCard(
      child: FsAsyncView<List<Map<String, dynamic>>>(
        value: async,
        what: 'trend',
        onRetry: () => ref.invalidate(trendProvider(metric)),
        loading: const FsSkeletonBox(height: 180),
        data: (points) => FsColumnChart(
          format: inrShort,
          data: [
            for (final p in points)
              FsBarDatum(
                month.format(DateTime.parse(p['period_start'].toString())),
                asDouble(p['value']),
                partial: p['partial'] == true,
              ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------------- leaderboard
class _Leaderboard extends ConsumerWidget {
  final AnalyticsRange range;
  final bool isExec;

  const _Leaderboard({required this.range, required this.isExec});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (range, 'revenue_invoiced');
    final async = ref.watch(leaderboardProvider(key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FsSectionHeader(isExec ? 'My rank (revenue)' : 'Leaderboard (revenue)'),
        FsCard(
          child: FsAsyncView<Map<String, dynamic>>(
            value: async,
            what: 'leaderboard',
            onRetry: () => ref.invalidate(leaderboardProvider(key)),
            loading: const FsSkeletonBox(height: 80),
            data: (board) {
              final entries = asMapList(board['entries']);
              if (entries.isEmpty) {
                return Text('No figures for this period yet.', style: AppTextStyles.bodySecondary);
              }
              if (isExec) {
                final me = entries.first;
                return Row(
                  children: [
                    const FsIconBadge(icon: Icons.emoji_events_outlined, tone: FsTone.warning),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'You are #${me['rank']} of ${board['team_size']} in your team, with '
                        '${formatInr(asDouble(me['value']))} invoiced.',
                        style: AppTextStyles.body,
                      ),
                    ),
                  ],
                );
              }
              return FsBarList(
                format: inrShort,
                labelWidth: 140,
                data: [
                  for (final e in entries.take(10))
                    FsBarDatum('#${e['rank']} ${e['name']}', asDouble(e['value'])),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------------- members / teams
class _Members extends ConsumerWidget {
  final AnalyticsRange range;

  const _Members({required this.range});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(memberActivityProvider(range));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FsSectionHeader('Team members'),
        FsAsyncView<List<MemberRow>>(
          value: async,
          what: 'team members',
          onRetry: () => ref.invalidate(memberActivityProvider(range)),
          loading: const FsSkeletonBox(height: 120),
          data: (all) => FsLocalPages<MemberRow>(
            items: all,
            builder: (_, rows) => FsCard(
              padding: EdgeInsets.zero,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Visits'), numeric: true),
                    DataColumn(label: Text('Verified'), numeric: true),
                    DataColumn(label: Text('Revenue'), numeric: true),
                    DataColumn(label: Text('Collected'), numeric: true),
                    DataColumn(label: Text('Overdue'), numeric: true),
                    DataColumn(label: Text('Alerts'), numeric: true),
                  ],
                  rows: [
                    for (final m in rows)
                      DataRow(
                        onSelectChanged: (_) =>
                            context.push('/location-history?user_id=${m.userId}'),
                        cells: [
                          DataCell(Text(m.name)),
                          DataCell(Text(m['visits'].round().toString())),
                          DataCell(Text('${m['verified_pct'].round()}%')),
                          DataCell(Text(inrShort(m['revenue_invoiced']))),
                          DataCell(Text(inrShort(m['collections']))),
                          DataCell(Text(m['followups_overdue'].round().toString())),
                          DataCell(
                            m['open_alerts'] > 0
                                ? FsStatusBadge(
                                    label: m['open_alerts'].round().toString(),
                                    tone: FsTone.danger,
                                  )
                                : const Text('0'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Teams extends ConsumerWidget {
  final AnalyticsRange range;

  const _Teams({required this.range});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(teamComparisonProvider(range));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FsSectionHeader('Teams (revenue)'),
        FsCard(
          child: FsAsyncView<List<Map<String, dynamic>>>(
            value: async,
            what: 'teams',
            onRetry: () => ref.invalidate(teamComparisonProvider(range)),
            loading: const FsSkeletonBox(height: 100),
            data: (rows) => rows.isEmpty
                ? Text('No teams yet.', style: AppTextStyles.bodySecondary)
                : FsBarList(
                    format: inrShort,
                    labelWidth: 140,
                    data: [
                      for (final t in rows)
                        FsBarDatum(
                          t['team_name']?.toString() ?? 'Team',
                          asDouble(t['revenue_invoiced']),
                          tone: FsTone.info,
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------------- funnel / ageing
class _Funnel extends ConsumerWidget {
  const _Funnel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(funnelProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FsSectionHeader('Lead funnel (last 90 days)'),
        FsCard(
          child: FsAsyncView<Map<String, dynamic>>(
            value: async,
            what: 'funnel',
            onRetry: () => ref.invalidate(funnelProvider),
            loading: const FsSkeletonBox(height: 120),
            data: (f) {
              final stages = asMapList(f['stages']);
              final sources = asMapList(f['sources']);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FsBarList(
                    format: (v) => v.round().toString(),
                    data: [
                      for (final s in stages)
                        FsBarDatum(
                          FsStatusBadge.humanize(s['stage'].toString()),
                          asDouble(s['count']),
                          tone: s['stage'] == 'converted'
                              ? FsTone.success
                              : (s['stage'] == 'lost' ? FsTone.danger : FsTone.teal),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Win rate of closed leads: ${asDouble(f['conversion_pct']).toStringAsFixed(0)}%',
                    style: AppTextStyles.label,
                  ),
                  if (sources.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text('By source', style: AppTextStyles.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    for (final s in sources)
                      Text(
                        '${FsStatusBadge.humanize(s['source'].toString())}: ${s['total']} leads, '
                        '${s['won']} won (${asDouble(s['conversion_pct']).toStringAsFixed(0)}%)',
                        style: AppTextStyles.bodySecondary,
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Ageing extends ConsumerWidget {
  const _Ageing();

  static const _labels = {
    'current': 'Not yet due',
    '1_30': '1–30 days',
    '31_60': '31–60 days',
    '61_90': '61–90 days',
    'over_90': 'Over 90 days',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ageingProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FsSectionHeader('Outstanding payments by age'),
        FsCard(
          child: FsAsyncView<Map<String, dynamic>>(
            value: async,
            what: 'outstanding payments',
            onRetry: () => ref.invalidate(ageingProvider),
            loading: const FsSkeletonBox(height: 120),
            data: (a) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FsBarList(
                  format: inrShort,
                  data: [
                    for (final b in asMapList(a['buckets']))
                      FsBarDatum(
                        _labels[b['bucket']] ?? b['bucket'].toString(),
                        asDouble(b['amount']),
                        tone: b['bucket'] == 'current' ? FsTone.teal : FsTone.warning,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Total outstanding ${formatInr(asDouble(a['total_outstanding']))} across '
                  '${a['open_payments']} payments',
                  style: AppTextStyles.label,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
