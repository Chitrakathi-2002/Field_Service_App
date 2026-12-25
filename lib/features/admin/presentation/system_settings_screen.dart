import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_dialog.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/admin_tools_repository.dart';

const _groupLabels = {
  'company': 'Company details on invoices and reports',
  'geofence': 'Geofencing & visit verification',
  'tracking': 'Location tracking',
  'attendance': 'Attendance',
  'notifications': 'Notifications',
  'lead_score': 'Lead scoring',
  'alerts': 'Performance alerts',
  'work_reports': 'Automatic work reports',
  'forecast': 'Forecasting',
  'audit': 'Audit trail',
};

/// Administrator controls: business rules, holidays and running scheduled tasks now.
class SystemSettingsScreen extends StatelessWidget {
  const SystemSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 3,
      child: MainShellLayout(
        title: 'System Settings',
        body: Column(
          children: [
            TabBar(
              tabs: [
                Tab(text: 'Rules'),
                Tab(text: 'Holidays'),
                Tab(text: 'Automation'),
              ],
            ),
            Expanded(child: TabBarView(children: [_RulesTab(), _HolidaysTab(), _AutomationTab()])),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------------- rules
class _RulesTab extends ConsumerStatefulWidget {
  const _RulesTab();

  @override
  ConsumerState<_RulesTab> createState() => _RulesTabState();
}

class _RulesTabState extends ConsumerState<_RulesTab> {
  final _edits = <String, Object?>{};
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(adminToolsRepositoryProvider).updateSettings(Map.of(_edits));
      _edits.clear();
      ref.invalidate(settingsProvider);
      if (mounted) showFsSnackBar(context, 'Settings saved', kind: FsSnackKind.success);
    } catch (e) {
      if (mounted) showFsError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(settingsProvider);
    return FsAsyncView<List<SettingItem>>(
      value: async,
      what: 'settings',
      onRetry: () => ref.invalidate(settingsProvider),
      data: (items) {
        final groups = <String, List<SettingItem>>{};
        for (final i in items) {
          groups.putIfAbsent(i.group, () => []).add(i);
        }
        return Stack(
          children: [
            ListView(
              padding: fsListPadding(context, hasFab: true),
              children: [
                for (final g in groups.entries) ...[
                  FsSectionHeader(_groupLabels[g.key] ?? FsStatusBadge.humanize(g.key)),
                  FsCard(
                    child: Column(
                      children: [
                        for (final s in g.value)
                          _SettingRow(
                            item: s,
                            edited: _edits.containsKey(s.key),
                            value: _edits.containsKey(s.key) ? _edits[s.key] : s.value,
                            onChanged: (v) => setState(() => _edits[s.key] = v),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ],
            ),
            if (_edits.isNotEmpty)
              Positioned(
                right: AppSpacing.lg,
                bottom: AppSpacing.lg,
                child: FloatingActionButton.extended(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save),
                  label: Text(_saving ? 'Saving…' : 'Save ${_edits.length} change(s)'),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SettingRow extends StatelessWidget {
  final SettingItem item;
  final Object? value;
  final bool edited;
  final ValueChanged<Object?> onChanged;

  const _SettingRow({
    required this.item,
    required this.value,
    required this.edited,
    required this.onChanged,
  });

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final label = Text(
      edited ? '${item.label} •' : item.label,
      style: edited
          ? AppTextStyles.label.copyWith(fontWeight: FontWeight.w700)
          : AppTextStyles.label,
    );
    final range = item.min != null && item.max != null ? '${item.min}–${item.max}' : null;

    switch (item.kind) {
      case 'bool':
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: label,
          value: value == true,
          onChanged: onChanged,
        );
      case 'weekdays':
        final selected = {for (final d in (value as List? ?? const [])) (d as num).toInt()};
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label,
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  for (var i = 0; i < 7; i++)
                    FilterChip(
                      label: Text(_days[i]),
                      selected: selected.contains(i),
                      onSelected: (on) {
                        final next = {...selected};
                        on ? next.add(i) : next.remove(i);
                        onChanged(next.toList()..sort());
                      },
                    ),
                ],
              ),
            ],
          ),
        );
      case 'dict':
        return _TextSetting(
          label: label,
          initial: const JsonEncoder.withIndent('  ').convert(value),
          helper: 'JSON',
          maxLines: 6,
          onChanged: (text) {
            try {
              onChanged(jsonDecode(text));
            } on FormatException {
              // Keep the last valid value until the JSON parses.
            }
          },
        );
      case 'int':
      case 'float':
        return _TextSetting(
          label: label,
          initial: '$value',
          helper: range == null ? null : 'Allowed $range',
          keyboard: TextInputType.number,
          onChanged: (text) {
            final v = item.kind == 'int' ? int.tryParse(text) : double.tryParse(text);
            if (v != null) onChanged(v);
          },
        );
      case 'text':
        return _TextSetting(
          label: label,
          initial: '${value ?? ''}',
          helper: item.max == null ? null : 'Up to ${item.max} characters',
          maxLines: (item.max ?? 0) > 150 ? 3 : 1,
          keyboard: (item.max ?? 0) > 150 ? TextInputType.multiline : TextInputType.text,
          onChanged: onChanged,
        );
      default: // str, time (HH:MM)
        return _TextSetting(
          label: label,
          initial: '${value ?? ''}',
          helper: item.kind == 'time' ? '24-hour HH:MM' : null,
          onChanged: onChanged,
        );
    }
  }
}

class _TextSetting extends StatefulWidget {
  final Widget label;
  final String initial;
  final String? helper;
  final int maxLines;
  final TextInputType keyboard;
  final ValueChanged<String> onChanged;

  const _TextSetting({
    required this.label,
    required this.initial,
    required this.onChanged,
    this.helper,
    this.maxLines = 1,
    this.keyboard = TextInputType.text,
  });

  @override
  State<_TextSetting> createState() => _TextSettingState();
}

class _TextSettingState extends State<_TextSetting> {
  late final _ctrl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          widget.label,
          const SizedBox(height: AppSpacing.xs),
          TextField(
            controller: _ctrl,
            maxLines: widget.maxLines,
            keyboardType: widget.keyboard,
            style: AppTextStyles.inputText,
            decoration: InputDecoration(
              helperText: widget.helper,
              helperMaxLines: 3,
              isDense: true,
            ),
            onChanged: widget.onChanged,
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------------- holidays
class _HolidaysTab extends ConsumerWidget {
  const _HolidaysTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(holidaysProvider);
    final fmt = DateFormats.weekdayDay;

    Future<void> add() async {
      final now = DateTime.now();
      final day = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: DateTime(now.year - 1),
        lastDate: DateTime(now.year + 2),
      );
      if (day == null || !context.mounted) return;
      final name = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Holiday on ${fmt.format(day)}'),
          content: FsDialogForm(
            child: FsTextField(label: 'Name', hint: 'Diwali', controller: name),
          ),
          actions: [
            const FsDialogDismiss.cancel(result: false),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
          ],
        ),
      );
      if (ok != true) return;
      try {
        await ref.read(adminToolsRepositoryProvider).addHoliday(day, name.text.trim());
        ref.invalidate(holidaysProvider);
      } catch (e) {
        if (context.mounted) showFsError(context, e);
      }
    }

    return FsAsyncView<List<Map<String, dynamic>>>(
      value: async,
      what: 'holidays',
      onRetry: () => ref.invalidate(holidaysProvider),
      data: (rows) => ListView(
        padding: fsListPadding(context),
        children: [
          Text(
            'Holidays are not working days: targets, pace and alerts skip them.',
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: add,
              icon: const Icon(Icons.add),
              label: const Text('Add holiday'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FsLocalPages<Map<String, dynamic>>(
            items: rows,
            builder: (_, shown) => Column(
              children: [
                for (final h in shown)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const FsIconBadge(icon: Icons.celebration_outlined, tone: FsTone.info),
                    title: Text(h['name']?.toString() ?? ''),
                    subtitle: Text(fmt.format(DateTime.parse(h['holiday_date'].toString()))),
                    trailing: IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        try {
                          await ref
                              .read(adminToolsRepositoryProvider)
                              .deleteHoliday(h['id'].toString());
                          ref.invalidate(holidaysProvider);
                        } catch (e) {
                          if (context.mounted) showFsError(context, e);
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------------- automation
class _AutomationTab extends ConsumerStatefulWidget {
  const _AutomationTab();

  @override
  ConsumerState<_AutomationTab> createState() => _AutomationTabState();
}

class _AutomationTabState extends ConsumerState<_AutomationTab> {
  final _running = <String>{};
  final _results = <String, String>{};

  Future<void> _run(String task) async {
    setState(() => _running.add(task));
    try {
      final result = await ref.read(adminToolsRepositoryProvider).runTask(task);
      _results[task] = result.entries.map((e) => '${e.key}: ${e.value}').join(', ');
    } catch (e) {
      _results[task] = describeError(e);
    } finally {
      if (mounted) setState(() => _running.remove(task));
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(automationTasksProvider);
    return FsAsyncView<List<(String, String)>>(
      value: async,
      what: 'tasks',
      onRetry: () => ref.invalidate(automationTasksProvider),
      data: (tasks) => ListView(
        padding: fsListPadding(context),
        children: [
          Text(
            'These run on a schedule in the worker. Run one now to see its effect without '
            'waiting (each run is recorded in the audit trail).',
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (task, label) in tasks)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: FsCard.flat(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: AppTextStyles.titleSmall),
                          Text(task, style: AppTextStyles.caption),
                          if (_results[task] != null)
                            Text(_results[task]!, style: AppTextStyles.bodySecondary),
                        ],
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: _running.contains(task) ? null : () => _run(task),
                      child: Text(_running.contains(task) ? 'Running…' : 'Run now'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
