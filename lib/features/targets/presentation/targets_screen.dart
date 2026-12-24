import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/formatting/money.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_charts.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../../team/data/team_repository.dart';
import '../data/target_repository.dart';

FsTone _statusTone(String status) => switch (status) {
  'achieved' || 'ahead' => FsTone.success,
  'on_track' => FsTone.teal,
  'behind' => FsTone.warning,
  'at_risk' || 'missed' => FsTone.danger,
  _ => FsTone.neutral,
};

String formatTargetValue(String metric, double v) =>
    isMoneyMetric(metric) ? formatInr(v) : v.round().toString();

class TargetsScreen extends ConsumerStatefulWidget {
  const TargetsScreen({super.key});

  @override
  ConsumerState<TargetsScreen> createState() => _TargetsScreenState();
}

class _TargetsScreenState extends ConsumerState<TargetsScreen> {
  String _periodType = 'month';
  late DateTime _start = periodStartFor('month', DateTime.now());

  late PageQuery _query = _period;

  /// All targets of the chosen period.
  PageQuery get _period =>
      PageQuery(filters: {'period_type': _periodType, 'period_start': isoDate(_start)});

  void _show(PageQuery query) => setState(() => _query = query);

  void _choosePeriod(String type, DateTime start) => setState(() {
    _periodType = type;
    _start = start;
    _query = _query.withFilters(_period.filters);
  });

  void _reload() => ref.invalidate(targetsProvider);

  Future<void> _act(Future<void> Function() action, String done) async {
    try {
      await action();
      _reload();
      if (mounted) showFsSnackBar(context, done, kind: FsSnackKind.success);
    } catch (e) {
      if (mounted) showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).value?.role ?? UserRole.fieldSalesExecutive;
    final canManage = role != UserRole.fieldSalesExecutive;
    final end = shiftPeriod(_periodType, _start, 1).subtract(const Duration(days: 1));
    final label = _periodType == 'month'
        ? DateFormat('MMMM yyyy').format(_start)
        : '${DateFormat('d MMM').format(_start)} – ${DateFormat('d MMM yyyy').format(end)}';

    return MainShellLayout(
      title: 'Targets',
      fabLift: FsPager.height,
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _showCreate(role == UserRole.salesAdministrator),
              icon: const Icon(Icons.add),
              label: const Text('New target'),
            )
          : null,
      body: Column(
        children: [
          FsListToolbar(
            filters: Padding(
              padding: EdgeInsets.symmetric(horizontal: ScreenSize.of(context).pagePadding),
              child: Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FsFilterChips<String>(
                    options: const [('month', 'Monthly'), ('week', 'Weekly')],
                    selected: _periodType,
                    padded: false,
                    onSelected: (t) => _choosePeriod(t, periodStartFor(t, DateTime.now())),
                  ),
                  IconButton(
                    tooltip: 'Previous period',
                    onPressed: () =>
                        _choosePeriod(_periodType, shiftPeriod(_periodType, _start, -1)),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(label, style: AppTextStyles.titleSmall),
                  IconButton(
                    tooltip: 'Next period',
                    onPressed: () =>
                        _choosePeriod(_periodType, shiftPeriod(_periodType, _start, 1)),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  FsFilterDropdown<String?>(
                    value: _query.filters['kind'],
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Teams and people')),
                      DropdownMenuItem(value: 'team', child: Text('Teams only')),
                      DropdownMenuItem(value: 'individual', child: Text('People only')),
                    ],
                    onChanged: (kind) => _show(_query.withFilters({'kind': kind})),
                  ),
                  if (canManage)
                    TextButton.icon(
                      onPressed: () => _act(() async {
                        final n = await ref
                            .read(targetRepositoryProvider)
                            .copyPrevious(_periodType, _start);
                        if (n == 0) {
                          throw const ApiException(
                            message:
                                'Nothing to copy: the previous period has no targets that '
                                'are missing here.',
                          );
                        }
                      }, 'Copied the previous period\'s targets'),
                      icon: const Icon(Icons.content_copy, size: 18),
                      label: const Text('Copy previous'),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: FsPagedList<SalesTarget>(
              provider: targetsProvider,
              query: _query,
              onQuery: _show,
              unfiltered: _period,
              what: 'targets',
              hasFab: canManage,
              sectionOf: (t) => t.isTeam ? 'Team targets' : 'Individual targets',
              empty: FsEmptyState(
                icon: Icons.flag_outlined,
                title: 'No targets for this period',
                message: canManage
                    ? 'Use "New target" or copy last period\'s targets.'
                    : 'Your supervisor has not set targets for this period yet.',
              ),
              itemBuilder: (t) => _card(t, canManage),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(SalesTarget t, bool canManage) {
    final tone = _statusTone(t.status);
    final expected = t.targetValue <= 0 ? null : t.expectedToDate / t.targetValue;
    return FsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(targetMetricLabels[t.metric] ?? t.metric, style: AppTextStyles.titleSmall),
                    Text(t.ownerName, style: AppTextStyles.bodySecondary),
                  ],
                ),
              ),
              FsStatusBadge(label: FsStatusBadge.humanize(t.status), tone: tone),
              if (canManage && !t.locked)
                PopupMenuButton<String>(
                  tooltip: 'Target actions',
                  onSelected: (a) => _onAction(a, t),
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'revise', child: Text('Change value')),
                    if (t.isTeam)
                      const PopupMenuItem(value: 'split', child: Text('Split across team')),
                    const PopupMenuItem(value: 'history', child: Text('Change history')),
                    if (!t.started) const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FsProgressBar(value: t.progressPct / 100, marker: expected, tone: tone),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${formatTargetValue(t.metric, t.actual)} of ${formatTargetValue(t.metric, t.targetValue)}'
            ' (${t.progressPct.toStringAsFixed(0)}%) • expected by now '
            '${formatTargetValue(t.metric, t.expectedToDate)} • '
            'day ${t.workingDaysElapsed} of ${t.workingDaysTotal} working days',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }

  Future<void> _onAction(String action, SalesTarget t) async {
    final repo = ref.read(targetRepositoryProvider);
    switch (action) {
      case 'revise':
        final result = await showDialog<(double, String?)>(
          context: context,
          builder: (_) => _ReviseDialog(target: t),
        );
        if (result == null) return;
        await _act(() => repo.revise(t.id, result.$1, result.$2), 'Target updated');
      case 'split':
        final method = await showDialog<String>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: const Text('Split across the team'),
            children: [
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, 'equal'),
                child: const Text('Equally between executives'),
              ),
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, 'last_period'),
                child: const Text('By each person\'s share of last period'),
              ),
            ],
          ),
        );
        if (method == null) return;
        await _act(() => repo.split(t.id, method), 'Target split across the team');
      case 'history':
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (_) => _RevisionsDialog(target: t),
        );
      case 'delete':
        if (!mounted) return;
        final ok = await confirmFsAction(
          context,
          title: 'Delete target?',
          message: 'Only targets whose period has not started can be deleted.',
          confirmLabel: 'Delete',
          destructive: true,
        );
        if (ok) await _act(() => repo.delete(t.id), 'Target deleted');
    }
  }

  Future<void> _showCreate(bool isAdmin) async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _CreateTargetDialog(isAdmin: isAdmin, periodType: _periodType, periodStart: _start),
    );
    if (created == true) _reload();
  }
}

class _ReviseDialog extends StatefulWidget {
  final SalesTarget target;

  const _ReviseDialog({required this.target});

  @override
  State<_ReviseDialog> createState() => _ReviseDialogState();
}

class _ReviseDialogState extends State<_ReviseDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _value = TextEditingController(text: widget.target.targetValue.toStringAsFixed(0));
  final _reason = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final started = widget.target.started;
    return AlertDialog(
      title: const Text('Change target'),
      content: FsDialogForm(
        formKey: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FsTextField(
              label: 'New value',
              controller: _value,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              validator: (v) =>
                  (double.tryParse(v ?? '') ?? 0) <= 0 ? 'Enter a positive number' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            FsTextField(
              label: started ? 'Reason (required, the period has started)' : 'Reason (optional)',
              controller: _reason,
              validator: (v) => started && (v == null || v.trim().length < 3)
                  ? 'Say why the target changes mid-period'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, (double.parse(_value.text), _reason.text.trim()));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _RevisionsDialog extends ConsumerWidget {
  final SalesTarget target;

  const _RevisionsDialog({required this.target});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final when = DateFormat('d MMM yyyy, h:mm a');
    return AlertDialog(
      title: const Text('Change history'),
      content: SizedBox(
        width: 420,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: ref.read(targetRepositoryProvider).revisions(target.id),
          builder: (context, snap) {
            if (snap.hasError) return Text(describeError(snap.error));
            if (!snap.hasData) return const FsSkeletonBox(height: 80);
            final rows = snap.data!;
            if (rows.isEmpty) return const Text('This target has not been changed.');
            return ListView(
              shrinkWrap: true,
              children: [
                for (final r in rows)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${formatTargetValue(target.metric, asDouble(r['old_value']))} → '
                      '${formatTargetValue(target.metric, asDouble(r['new_value']))}',
                    ),
                    subtitle: Text(
                      '${r['reason'] ?? ''}\n'
                      '${asDateTime(r['created_at']) != null ? when.format(asDateTime(r['created_at'])!) : ''}',
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    );
  }
}

class _CreateTargetDialog extends ConsumerStatefulWidget {
  final bool isAdmin;
  final String periodType;
  final DateTime periodStart;

  const _CreateTargetDialog({
    required this.isAdmin,
    required this.periodType,
    required this.periodStart,
  });

  @override
  ConsumerState<_CreateTargetDialog> createState() => _CreateTargetDialogState();
}

class _CreateTargetDialogState extends ConsumerState<_CreateTargetDialog> {
  final _formKey = GlobalKey<FormState>();
  final _value = TextEditingController();
  String _metric = 'revenue';

  /// `team:ID` or `user:ID`.
  String? _owner;
  bool _saving = false;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _owner == null) return;
    setState(() => _saving = true);
    final (kind, id) = (_owner!.split(':').first, _owner!.split(':').last);
    try {
      await ref
          .read(targetRepositoryProvider)
          .create(
            periodType: widget.periodType,
            periodStart: widget.periodStart,
            metric: _metric,
            value: double.parse(_value.text),
            teamId: kind == 'team' ? id : null,
            userId: kind == 'user' ? id : null,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showFsError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final teams = ref.watch(targetTeamsProvider(widget.isAdmin)).value ?? const [];
    final people = ref.watch(peopleProvider).value ?? const [];
    final owners = [
      for (final (id, name) in teams) ('team:$id', 'Team: $name'),
      for (final p in people)
        if (p.role == UserRole.fieldSalesExecutive) ('user:${p.id}', p.name),
    ];
    return AlertDialog(
      title: const Text('New target'),
      content: FsDialogForm(
        formKey: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FsDropdownField<String>(
              label: 'For',
              value: _owner,
              items: [
                for (final (v, label) in owners) DropdownMenuItem(value: v, child: Text(label)),
              ],
              onChanged: (v) => setState(() => _owner = v),
              validator: (v) => v == null ? 'Choose a team or person' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            FsDropdownField<String>(
              label: 'Measure',
              value: _metric,
              items: [
                for (final e in targetMetricLabels.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _metric = v ?? 'revenue'),
            ),
            const SizedBox(height: AppSpacing.md),
            FsTextField(
              label: isMoneyMetric(_metric) ? 'Target (₹)' : 'Target (count)',
              controller: _value,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              validator: (v) =>
                  (double.tryParse(v ?? '') ?? 0) <= 0 ? 'Enter a positive number' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Create'),
        ),
      ],
    );
  }
}
