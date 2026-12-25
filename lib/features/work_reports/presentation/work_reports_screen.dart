import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/formatting/money.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/time/clock.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_live_refresh.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../../routing/app_routes.dart';
import '../../admin/application/admin_providers.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../data/work_report_repository.dart';
import 'work_report_parts.dart';

/// Automatic work reports. Managers see one day of everyone; with a [userId], and for an
/// executive always, one person's days.
class WorkReportsScreen extends ConsumerWidget {
  final String? userId;
  final DateTime? day;

  const WorkReportsScreen({super.key, this.userId, this.day});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authProvider).value;
    if (me == null) return const SizedBox.shrink();
    final own = me.role == UserRole.fieldSalesExecutive;
    final person = own ? me.id : userId;
    return MainShellLayout(
      title: own ? 'My Work Report' : 'Work Reports',
      body: person != null
          ? _PersonReports(userId: person, own: own)
          : _DayReports(
              day: day ?? DateUtils.dateOnly(ref.watch(clockProvider)()),
              isAdmin: me.role == UserRole.salesAdministrator,
            ),
    );
  }
}

/// One choice in the filter row: a rating or a day status, or neither for all.
typedef _Choice = ({String? rating, String? status});

const _Choice _all = (rating: null, status: null);

_Choice _choiceIn(PageQuery query) =>
    (rating: query.filters['rating'], status: query.filters['day_status']);

PageQuery _choose(PageQuery query, _Choice choice) =>
    query.withFilters({'rating': choice.rating, 'day_status': choice.status});

const List<(_Choice, String)> _ratings = [
  (_all, 'All'),
  ((rating: 'needs_attention', status: null), 'Needs attention'),
  ((rating: 'ok', status: null), 'OK'),
  ((rating: 'good', status: null), 'Good'),
  ((rating: null, status: 'leave'), 'On leave'),
];

/// Today has no ratings yet.
const List<(_Choice, String)> _todayStatuses = [
  (_all, 'All'),
  ((rating: null, status: 'no_record'), 'Not checked in'),
  ((rating: null, status: 'on_duty'), 'On duty'),
  ((rating: null, status: 'present'), 'Checked out'),
  ((rating: null, status: 'leave'), 'On leave'),
];

// ------------------------------------------------------------------------------ one day
class _DayReports extends ConsumerStatefulWidget {
  final DateTime day;
  final bool isAdmin;

  const _DayReports({required this.day, required this.isAdmin});

  @override
  ConsumerState<_DayReports> createState() => _DayReportsState();
}

class _DayReportsState extends ConsumerState<_DayReports> with PagedListState {
  late DateTime _day = widget.day;

  PageQuery get _unfiltered => PageQuery(filters: {'date': isoDate(_day)});

  @override
  PageQuery get initialQuery => _unfiltered;

  /// Another day, for the same team and search. Ratings and statuses differ between today and
  /// other days, so that filter starts again.
  void _showDay(DateTime day) {
    _day = day;
    showQuery(_choose(query, _all).withFilters({'date': isoDate(day)}));
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(ref.watch(clockProvider)());
    final isToday = DateUtils.isSameDay(_day, today);
    final teamId = query.filters['team_id'];
    final summaryOf = workReportSummaryProvider((day: isoDate(_day), teamId: teamId));
    final summary = ref.watch(summaryOf).value;

    String withCount((_Choice, String) option) {
      if (summary == null) return option.$2;
      final (choice, label) = option;
      final count = choice.rating != null
          ? summary.withRating(choice.rating!)
          : choice.status != null
          ? summary.withStatus(choice.status!)
          : summary.total;
      return '$label ($count)';
    }

    return FsLiveRefresh(
      onRefresh: () => ref.invalidate(summaryOf),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: ScreenSize.of(context).pagePadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DayStepper(day: _day, today: today, onDay: _showDay),
                    if (widget.isAdmin)
                      _TeamFilter(
                        teamId: teamId,
                        onTeam: (id) => showQuery(query.withFilters({'team_id': id})),
                      ),
                    if (summary != null && summary.total > 0)
                      Text(
                        '${summary.visits} ${summary.visits == 1 ? 'visit' : 'visits'} • '
                        '${formatInr(summary.collections)} collected',
                        style: AppTextStyles.bodySecondary,
                      ),
                  ],
                ),
              ],
            ),
          ),
          FsListToolbar(
            search: FsSearchField(
              hint: 'Search by name',
              value: query.search,
              onChanged: (text) => showQuery(query.withSearch(text)),
            ),
            filters: FsFilterChips<_Choice>(
              options: [
                for (final option in isToday ? _todayStatuses : _ratings)
                  (option.$1, withCount(option)),
              ],
              selected: _choiceIn(query),
              onSelected: (choice) => showQuery(_choose(query, choice)),
            ),
          ),
          Expanded(
            child: FsPagedList<WorkReport>(
              provider: workReportsProvider,
              query: query,
              onQuery: showQuery,
              unfiltered: _unfiltered,
              onRefresh: () => ref.invalidate(summaryOf),
              what: 'work reports',
              empty: const FsEmptyState(
                icon: Icons.assignment_outlined,
                title: 'No reports for this day',
                message: 'On holidays and days off only those who worked have a report.',
              ),
              itemBuilder: (r) => _ReportCard(
                report: r,
                leading: FsAvatar(name: r.userName, radius: 20),
                title: r.userName,
                teamName: widget.isAdmin ? r.teamName ?? 'No team' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamFilter extends ConsumerWidget {
  final String? teamId;
  final ValueChanged<String?> onTeam;

  const _TeamFilter({required this.teamId, required this.onTeam});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teams = ref.watch(adminTeamsProvider).value ?? const [];
    return FsFilterDropdown<String?>(
      value: teams.any((t) => t.id == teamId) ? teamId : null,
      items: [
        const DropdownMenuItem(value: null, child: Text('All teams')),
        for (final t in teams) DropdownMenuItem(value: t.id, child: Text(t.name)),
      ],
      onChanged: onTeam,
    );
  }
}

// --------------------------------------------------------------------------- one person
class _PersonReports extends ConsumerStatefulWidget {
  final String userId;
  final bool own;

  const _PersonReports({required this.userId, required this.own});

  @override
  ConsumerState<_PersonReports> createState() => _PersonReportsState();
}

class _PersonReportsState extends ConsumerState<_PersonReports> with PagedListState {
  @override
  PageQuery get initialQuery => PageQuery(filters: {'user_id': widget.userId});

  @override
  Widget build(BuildContext context) {
    final todayOf = workReportProvider((
      userId: widget.userId,
      day: isoDate(ref.watch(clockProvider)()),
    ));
    final today = ref.watch(todayOf).value;
    final pad = ScreenSize.of(context).pagePadding;

    return FsLiveRefresh(
      onRefresh: () => ref.invalidate(todayOf),
      child: Column(
        children: [
          if (today != null)
            Padding(
              padding: EdgeInsets.fromLTRB(pad, AppSpacing.md, pad, 0),
              child: _ReportCard(
                report: today,
                leading: widget.own
                    ? const FsIconBadge(icon: Icons.today_outlined)
                    : FsAvatar(name: today.userName, radius: 20),
                title: widget.own ? 'Today so far' : '${today.userName} today',
              ),
            ),
          FsListToolbar(
            filters: FsFilterChips<_Choice>(
              options: _ratings,
              selected: _choiceIn(query),
              onSelected: (choice) => showQuery(_choose(query, choice)),
            ),
          ),
          Expanded(
            child: FsPagedList<WorkReport>(
              provider: workReportsProvider,
              query: query,
              onQuery: showQuery,
              unfiltered: initialQuery,
              onRefresh: () => ref.invalidate(todayOf),
              what: 'work reports',
              empty: const FsEmptyState(
                icon: Icons.assignment_outlined,
                title: 'No finished days yet',
                message: 'The report of a day is saved during the night after it.',
              ),
              itemBuilder: (r) =>
                  _ReportCard(report: r, title: DateFormats.weekdayDay.format(r.day)),
            ),
          ),
        ],
      ),
    );
  }
}

/// One report in a list: the day in a line, and what was wrong with it.
class _ReportCard extends StatelessWidget {
  final WorkReport report;
  final Widget? leading;
  final String title;
  final String? teamName;

  const _ReportCard({required this.report, this.leading, required this.title, this.teamName});

  @override
  Widget build(BuildContext context) {
    final r = report;
    return FsListCard(
      leading: leading,
      title: title,
      subtitle: [
        ?teamName,
        if (r.changedAfterReview) 'Changed after review' else if (r.reviewedAt != null) 'Reviewed',
        ?dutyHours(r),
      ].join(' • '),
      detail: r.summary,
      trailing: WorkReportBadge(r),
      footer: r.reasons.isEmpty
          ? null
          : Text(
              r.reasons.map((reason) => reason.text).join(' • '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                color: (r.reasons.first.serious ? FsTone.danger : FsTone.warning).foreground,
              ),
            ),
      onTap: () => context.push(AppRoutes.workReport(r.userId, r.day)),
    );
  }
}
