import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/formatting/money.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/network/json.dart';
import '../../../core/theme/app_icon_size.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/time/clock.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_info_row.dart';
import '../../../core/widgets/fs_live_refresh.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_stat_tile.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../../routing/app_routes.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../data/work_report_repository.dart';
import 'work_report_parts.dart';

/// Everything one person did on one day, the rating with its reasons, and the supervisor's
/// remark. Today's refreshes by itself.
class WorkReportDetailScreen extends ConsumerStatefulWidget {
  final String userId;
  final DateTime day;

  const WorkReportDetailScreen({super.key, required this.userId, required this.day});

  @override
  ConsumerState<WorkReportDetailScreen> createState() => _WorkReportDetailScreenState();
}

class _WorkReportDetailScreenState extends ConsumerState<WorkReportDetailScreen> {
  late DateTime _day = widget.day;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(ref.watch(clockProvider)());
    final provider = workReportProvider((userId: widget.userId, day: isoDate(_day)));
    final canReview = ref.watch(authProvider).value?.role != UserRole.fieldSalesExecutive;

    return MainShellLayout(
      title: 'Work Report',
      body: FsLiveRefresh(
        onRefresh: () {
          if (DateUtils.isSameDay(_day, today)) ref.invalidate(provider);
        },
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.md),
            DayStepper(day: _day, today: today, onDay: (day) => setState(() => _day = day)),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.refresh(provider.future),
                child: FsAsyncView<WorkReport?>(
                  value: ref.watch(provider),
                  what: 'the work report',
                  onRetry: () => ref.invalidate(provider),
                  isEmpty: (report) => report == null,
                  empty: const FsEmptyState(
                    icon: Icons.assignment_outlined,
                    title: 'No report for this day',
                    message: 'It was a day off, or the account was not in use yet.',
                  ),
                  data: (report) => _Report(
                    report!,
                    canReview: canReview,
                    onReviewed: () {
                      ref.invalidate(provider);
                      ref.invalidate(workReportsProvider);
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Report extends StatelessWidget {
  final WorkReport report;
  final bool canReview;
  final VoidCallback onReviewed;

  const _Report(this.report, {required this.canReview, required this.onReviewed});

  @override
  Widget build(BuildContext context) {
    final r = report;
    final sections = _sections(r);
    return ListView(
      key: PageStorageKey(r.day),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: fsListPadding(context),
      children: [
        _Header(r),
        const SizedBox(height: AppSpacing.lg),
        _Numbers(r),
        for (final (title, rows) in sections) ...[
          const SizedBox(height: AppSpacing.xl),
          FsSectionHeader('$title (${rows.length})'),
          FsCard(
            child: Column(
              children: [
                for (final (i, row) in rows.indexed) ...[
                  if (i > 0) const Divider(height: AppSpacing.xxl),
                  row,
                ],
              ],
            ),
          ),
        ],
        if (sections.isEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Text('Nothing was recorded on this day.', style: AppTextStyles.bodySecondary),
        ],
        if (r.metrics['location_shared'] == true) ...[
          const SizedBox(height: AppSpacing.xl),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () =>
                  context.push(AppRoutes.locationHistoryFor(userId: r.userId, day: r.day)),
              icon: const Icon(Icons.timeline, size: AppIconSize.sm),
              label: const Text('View route'),
            ),
          ),
        ],
        if (canReview && r.id != null) ...[
          const SizedBox(height: AppSpacing.xl),
          // A new box per report and review, so it always starts from what is saved.
          _ReviewBox(r, key: ValueKey((r.id, r.reviewedAt)), onReviewed: onReviewed),
        ] else if (r.reviewNote != null) ...[
          const SizedBox(height: AppSpacing.xl),
          FsCard(
            child: FsInfoRow(
              icon: Icons.rate_review_outlined,
              tone: FsTone.info,
              alignTop: true,
              title: 'Remark from ${r.reviewedByName ?? 'your supervisor'}',
              subtitle: r.reviewNote,
            ),
          ),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final WorkReport report;

  const _Header(this.report);

  @override
  Widget build(BuildContext context) {
    final r = report;
    final changed = r.changedAt == null
        ? ''
        : ' on ${DateFormats.dayMonthTime.format(r.changedAt!)}';
    return FsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FsAvatar(name: r.userName, radius: 22),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.userName, style: AppTextStyles.titleMedium),
                    Text(
                      [r.teamName ?? 'No team', ?dutyHours(r)].join(' • '),
                      style: AppTextStyles.bodySecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              WorkReportBadge(r),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(r.summary, style: AppTextStyles.body),
          for (final reason in r.reasons) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  reason.serious ? Icons.error_outline : Icons.info_outline,
                  size: AppIconSize.sm,
                  color: (reason.serious ? FsTone.danger : FsTone.warning).foreground,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(reason.text, style: AppTextStyles.body)),
              ],
            ),
          ],
          if (r.metrics['note'] != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Note: ${r.metrics['note']}', style: AppTextStyles.bodySecondary),
          ],
          if (r.revision > 1 || r.live) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              r.live
                  ? 'The day is not over. The rating comes tonight.'
                  : r.changedAfterReview
                  ? 'Changed after the review$changed: an entry came in later.'
                  : 'Updated$changed: an entry came in later.',
              style: AppTextStyles.caption,
            ),
          ],
        ],
      ),
    );
  }
}

class _Numbers extends StatelessWidget {
  final WorkReport report;

  const _Numbers(this.report);

  @override
  Widget build(BuildContext context) {
    final r = report, m = r.metrics;
    final duty = m['duty_minutes'], km = asDoubleOrNull(m['distance_km']);
    final expected = m['expected_visits'];
    final due = asInt(m['followups_due']);
    final compact = ScreenSize.of(context).isCompact;
    final tiles = [
      FsStatTile(
        icon: Icons.schedule,
        value: duty == null ? '—' : formatMinutes(asInt(duty)),
        label: r.dayStatus == 'no_checkout' ? 'No check-out' : 'On duty',
        tone: FsTone.info,
      ),
      FsStatTile(
        icon: Icons.route_outlined,
        value: km == null ? '—' : '${km.toStringAsFixed(1)} km',
        label: km != null || r.checkInAt == null
            ? 'Distance'
            : m['location_shared'] == false
            ? 'Location off'
            : 'After check-out',
        tone: FsTone.teal,
      ),
      FsStatTile(
        icon: Icons.place_outlined,
        value: '${asInt(m['visits'])}',
        label: expected == null ? 'Visits' : 'Visits (goal $expected)',
      ),
      FsStatTile(
        icon: Icons.event_available_outlined,
        value: due == 0 ? '0' : '${asInt(m['followups_due_done'])} of $due',
        label: due == 0 ? 'Follow-ups due' : 'Follow-ups done',
        tone: FsTone.warning,
      ),
      FsStatTile(
        icon: Icons.receipt_long_outlined,
        value: formatInr(asDouble(m['revenue_invoiced'])),
        label: 'Invoiced',
        tone: FsTone.info,
      ),
      FsStatTile(
        icon: Icons.payments_outlined,
        value: formatInr(asDouble(m['collections'])),
        label: 'Collected',
        tone: FsTone.success,
      ),
    ];
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: compact ? 2 : 3,
        mainAxisExtent: 92,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
      ),
      children: tiles,
    );
  }
}

/// The sections that have something in them.
List<(String, List<Widget>)> _sections(WorkReport r) {
  Widget amount(Object? value) => Padding(
    padding: const EdgeInsets.only(left: AppSpacing.sm),
    child: Text(formatInr(asDouble(value)), style: AppTextStyles.titleSmall),
  );
  FsInfoRow row(IconData icon, FsTone tone, Object? title, List<String?> parts, [Widget? end]) =>
      FsInfoRow(
        icon: icon,
        iconSize: 34,
        tone: tone,
        alignTop: true,
        title: title?.toString() ?? '—',
        subtitle: parts.whereType<String>().where((p) => p.isNotEmpty).join(' • '),
        trailing: end,
      );
  String at(Map<String, dynamic> entry) => formatApiTime('${entry['time'] ?? ''}');
  String words(Object? raw) => FsStatusBadge.humanize('${raw ?? ''}');

  final all = <(String, List<Widget>)>[
    (
      'Visits',
      [
        for (final v in r.section('visits'))
          row(
            Icons.storefront_outlined,
            switch (v['gps']) {
              'verified' => FsTone.success,
              'outside_radius' || 'mock_location_suspected' => FsTone.danger,
              _ => FsTone.neutral,
            },
            v['customer'],
            [
              at(v),
              v['purpose']?.toString(),
              words(v['status']),
              _gps(v),
              if (v['minutes'] != null) '${v['minutes']} min there',
            ],
          ),
      ],
    ),
    (
      'Follow-ups',
      [
        for (final f in r.section('follow_ups'))
          row(
            f['done'] == true ? Icons.check_circle_outline : Icons.radio_button_unchecked,
            f['done'] == true ? FsTone.success : FsTone.warning,
            f['with'],
            [
              words(f['type']),
              f['objective']?.toString(),
              if (f['due'] == isoDate(r.day)) at(f) else 'Due ${formatApiDay('${f['due']}')}',
              f['done'] == true ? 'Done' : 'Not done',
            ],
          ),
      ],
    ),
    (
      'New customers',
      [
        for (final c in r.section('customers'))
          row(Icons.person_add_alt_outlined, FsTone.teal, c['name'], [c['city']?.toString()]),
      ],
    ),
    (
      'Leads',
      [
        for (final l in r.section('leads'))
          row(
            Icons.filter_alt_outlined,
            switch (l['event']) {
              'won' => FsTone.success,
              'lost' => FsTone.danger,
              _ => FsTone.info,
            },
            l['company'],
            [
              switch (l['event']) {
                'won' => 'Won',
                'lost' => 'Lost',
                _ => 'New lead',
              },
            ],
            l['value'] == null ? null : amount(l['value']),
          ),
      ],
    ),
    (
      'Invoices',
      [
        for (final i in r.section('invoices'))
          row(Icons.receipt_long_outlined, FsTone.info, i['customer'], [
            i['number']?.toString(),
          ], amount(i['amount'])),
      ],
    ),
    (
      'Payments',
      [
        for (final p in r.section('payments'))
          row(
            Icons.payments_outlined,
            p['counted'] == false ? FsTone.neutral : FsTone.success,
            p['customer'],
            [
              at(p),
              p['invoice']?.toString(),
              if (p['counted'] == false)
                "Collected on ${p['other_person'] ?? 'someone else'}'s invoice, counted there"
              else if (p['other_person'] != null)
                'Collected by ${p['other_person']}',
            ],
            amount(p['amount']),
          ),
      ],
    ),
    (
      'Complaints',
      [
        for (final c in r.section('complaints'))
          row(Icons.support_agent_outlined, FsTone.warning, c['customer'], [
            c['number']?.toString(),
            words(c['type']),
          ]),
      ],
    ),
    (
      'Expenses',
      [
        for (final e in r.section('expenses'))
          row(Icons.request_quote_outlined, FsTone.neutral, words(e['category']), [
            e['description']?.toString(),
          ], amount(e['amount'])),
      ],
    ),
  ];
  return [
    for (final section in all)
      if (section.$2.isNotEmpty) section,
  ];
}

/// What the phone's location said about a visit.
String? _gps(Map<String, dynamic> visit) => switch (visit['gps']) {
  'verified' => 'GPS verified',
  'outside_radius' =>
    visit['distance_m'] == null ? 'Not at the customer' : '${_away(visit['distance_m'])} away',
  'mock_location_suspected' => 'Suspected fake location',
  'customer_unlocated' => 'Customer has no saved location',
  'low_accuracy' => 'GPS was not accurate enough',
  _ => 'No GPS',
};

String _away(Object? metres) {
  final m = asInt(metres);
  return m < 1000 ? '$m m' : '${(m / 1000).toStringAsFixed(1)} km';
}

class _ReviewBox extends ConsumerStatefulWidget {
  final WorkReport report;
  final VoidCallback onReviewed;

  const _ReviewBox(this.report, {super.key, required this.onReviewed});

  @override
  ConsumerState<_ReviewBox> createState() => _ReviewBoxState();
}

class _ReviewBoxState extends ConsumerState<_ReviewBox> {
  late final _note = TextEditingController(text: widget.report.reviewNote);
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(workReportRepositoryProvider).review(widget.report.id!, _note.text.trim());
      if (!mounted) return;
      showFsSnackBar(context, 'Marked as reviewed', kind: FsSnackKind.success);
      widget.onReviewed();
    } catch (e) {
      if (mounted) showFsError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    return FsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FsTextField(
            label: 'Your remark (optional)',
            hint: 'Good work at Apex, please check out in the evening',
            controller: _note,
            maxLines: 3,
            inputFormatters: [LengthLimitingTextInputFormatter(1000)],
            helperText: r.reviewedAt == null
                ? '${r.userName} can read it.'
                : 'Reviewed by ${r.reviewedByName ?? 'a former user'} on '
                      '${DateFormats.dayMonthTime.format(r.reviewedAt!)}',
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: FsButton(
              text: r.reviewedAt == null ? 'Mark as reviewed' : 'Save again',
              width: 200,
              isLoading: _saving,
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }
}
