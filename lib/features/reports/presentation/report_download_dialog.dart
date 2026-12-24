import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/files/file_action_buttons.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/time/clock.dart';
import '../../../core/widgets/fs_dialog.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_loader.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../admin/application/admin_providers.dart';
import '../../team/data/team_repository.dart';
import '../data/report_repository.dart';

/// Lets the user choose format, period and people, then save or share the report. [query] is
/// what a list screen shows now: its search and filters are chosen beforehand.
Future<void> showReportDownload(
  BuildContext context,
  String reportKey, {
  PageQuery query = const PageQuery(),
}) => showDialog<void>(
  context: context,
  builder: (_) => _ReportDialog(reportKey: reportKey, query: query),
);

/// The download button in the top bar of a list screen.
class ReportDownloadAction extends StatelessWidget {
  final String reportKey;
  final PageQuery query;

  const ReportDownloadAction({super.key, required this.reportKey, required this.query});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Download report',
    icon: const Icon(Icons.download),
    onPressed: () => showReportDownload(context, reportKey, query: query),
  );
}

/// Single-choice chips that wrap, so all of them are in sight in a narrow dialog.
class _Choices<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  const _Choices({required this.options, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    children: [
      for (final (value, label) in options)
        ChoiceChip(
          label: Text(label),
          selected: value == selected,
          showCheckmark: false,
          onSelected: (_) => onSelected(value),
        ),
    ],
  );
}

enum _Period { thisMonth, lastMonth, year, custom }

class _ReportDialog extends ConsumerStatefulWidget {
  final String reportKey;
  final PageQuery query;

  const _ReportDialog({required this.reportKey, required this.query});

  @override
  ConsumerState<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends ConsumerState<_ReportDialog> {
  late final DateTime _today = DateUtils.dateOnly(ref.read(clockProvider)());
  late _Period _period = _Period.thisMonth;
  late DateTimeRange _range = _rangeOf(_Period.thisMonth);
  late String _search = widget.query.search;
  late String? _status = widget.query.filters['status'];
  String _format = 'pdf';
  String? _teamId;
  String? _userId;

  @override
  void initState() {
    super.initState();
    final from = DateTime.tryParse(widget.query.filters['from'] ?? '');
    final to = DateTime.tryParse(widget.query.filters['to'] ?? '');
    if (from == null || to == null) return;
    _range = DateTimeRange(start: from, end: to);
    _period = [
      _Period.thisMonth,
      _Period.lastMonth,
    ].firstWhere((p) => _rangeOf(p).start == from, orElse: () => _Period.custom);
  }

  DateTimeRange _rangeOf(_Period period) {
    final (y, m) = (_today.year, _today.month);
    return switch (period) {
      _Period.lastMonth => DateTimeRange(start: DateTime(y, m - 1), end: DateTime(y, m, 0)),
      // The Indian financial year starts on 1 April.
      _Period.year => DateTimeRange(start: DateTime(m >= 4 ? y : y - 1, 4), end: _today),
      _ => DateTimeRange(start: DateTime(y, m), end: DateTime(y, m + 1, 0)),
    };
  }

  void _show(_Period period, DateTimeRange range) => setState(() {
    _period = period;
    _range = range;
  });

  /// A team or a person: choosing one clears the other.
  void _choose({String? teamId, String? userId}) => setState(() {
    _teamId = teamId;
    _userId = userId;
  });

  Future<void> _choosePeriod(_Period period) async {
    if (period != _Period.custom) {
      _show(period, _rangeOf(period));
      return;
    }
    final last = DateTime(_today.year, _today.month + 1, 0);
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(_today.year - 5),
      lastDate: last,
      currentDate: _today,
      initialDateRange: _range.end.isAfter(last)
          ? DateTimeRange(start: _range.start, end: last)
          : _range,
    );
    if (range != null && mounted) _show(_Period.custom, range);
  }

  Map<String, String> _filters(ReportInfo report) => {
    if (report.hasPeriod) ...{'from': isoDate(_range.start), 'to': isoDate(_range.end)},
    'team_id': ?_teamId,
    'user_id': ?_userId,
    'status': ?_statusFor(report),
    if (_search.isNotEmpty) 'search': _search,
  };

  /// The screen's status, unless the report has no such status (collected payments are not
  /// outstanding).
  String? _statusFor(ReportInfo report) =>
      report.statuses.any((s) => s.$1 == _status) ? _status : null;

  static Widget _gap(Widget field) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg),
    child: field,
  );

  Widget _choice<T>(
    AsyncValue<List<T>> options, {
    required String label,
    required String everything,
    required String? value,
    required (String, String) Function(T) read,
    required VoidCallback retry,
    required ValueChanged<String?> onChanged,
  }) {
    final items = options.value;
    if (items == null) {
      return options.hasError
          ? Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: retry, child: Text("Couldn't load $label. Try again")),
            )
          : const FsLoader();
    }
    return FsDropdownField<String?>(
      // The field keeps its own value: a new key shows the one set by the other dropdown.
      key: ValueKey('$label $value'),
      label: label,
      value: value,
      items: [
        DropdownMenuItem(value: null, child: Text(everything)),
        for (final (id, name) in items.map(read))
          DropdownMenuItem(
            value: id,
            child: Text(name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _form(ReportInfo report) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(report.description, style: AppTextStyles.bodySecondary),
      _gap(const Text('Format', style: AppTextStyles.inputLabel)),
      const SizedBox(height: AppSpacing.xs),
      _Choices<String>(
        options: const [('pdf', 'PDF'), ('xlsx', 'Excel')],
        selected: _format,
        onSelected: (format) => setState(() => _format = format),
      ),
      if (report.hasPeriod) ...[
        _gap(const Text('Period', style: AppTextStyles.inputLabel)),
        const SizedBox(height: AppSpacing.xs),
        _Choices<_Period>(
          options: const [
            (_Period.thisMonth, 'This month'),
            (_Period.lastMonth, 'Last month'),
            (_Period.year, 'Financial year'),
            (_Period.custom, 'Choose dates'),
          ],
          selected: _period,
          onSelected: _choosePeriod,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${DateFormats.day.format(_range.start)} to ${DateFormats.day.format(_range.end)}',
          style: AppTextStyles.caption,
        ),
      ],
      if (report.canChooseTeam)
        _gap(
          _choice(
            ref.watch(adminTeamsProvider),
            label: 'Team',
            everything: 'All teams',
            value: _teamId,
            read: (t) => (t.id, t.name),
            retry: () => ref.invalidate(adminTeamsProvider),
            onChanged: (id) => _choose(teamId: id),
          ),
        ),
      if (report.canChoosePerson)
        _gap(
          _choice(
            ref.watch(peopleProvider),
            label: 'Person',
            everything: 'Everyone',
            value: _userId,
            read: (p) => (p.id, p.name),
            retry: () => ref.invalidate(peopleProvider),
            onChanged: (id) => _choose(userId: id),
          ),
        ),
      if (report.statuses.isNotEmpty)
        _gap(
          FsDropdownField<String?>(
            label: 'Status',
            value: _statusFor(report),
            items: [
              const DropdownMenuItem(value: null, child: Text('All')),
              for (final (value, label) in report.statuses)
                DropdownMenuItem(value: value, child: Text(label)),
            ],
            onChanged: (status) => setState(() => _status = status),
          ),
        ),
      if (_search.isNotEmpty)
        _gap(
          Align(
            alignment: Alignment.centerLeft,
            child: InputChip(
              label: Text('Only "$_search"'),
              deleteButtonTooltipMessage: 'Remove search',
              onDeleted: () => setState(() => _search = ''),
            ),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final reports = ref.watch(reportsProvider);
    final report = reports.value?.where((r) => r.key == widget.reportKey).firstOrNull;
    return AlertDialog(
      title: Text(report?.title ?? 'Download report'),
      content: FsDialogForm(
        child: report != null
            ? _form(report)
            : reports.isLoading
            ? const FsLoader()
            : Text(
                reports.hasError
                    ? describeError(reports.error!)
                    : 'This report is not available to you.',
              ),
      ),
      actions: [
        const FsDialogDismiss.close(),
        if (report != null)
          FileActionButtons(
            fetch: () =>
                ref.read(reportRepositoryProvider).download(report.key, _format, _filters(report)),
          ),
      ],
    );
  }
}
