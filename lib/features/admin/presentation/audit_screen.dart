import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/admin_tools_repository.dart';

final _when = DateFormat('d MMM yyyy, h:mm:ss a');

FsTone _toneFor(String action) {
  if (action.contains('DELETE') || action.contains('MERGED') || action.contains('REJECT')) {
    return FsTone.danger;
  }
  if (action.contains('VIEWED') || action.contains('EXPORTED')) return FsTone.info;
  if (action.contains('CREATED') || action.contains('GRANTED')) return FsTone.success;
  return FsTone.teal;
}

/// The append-only audit trail (administrators): who did what, when, with before/after
/// values. Entries cannot be edited or deleted, by anyone.
class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  PageQuery _query = const PageQuery();

  void _show(PageQuery query) => setState(() => _query = query);

  static const _entityTypes = [
    'customer',
    'lead',
    'visit',
    'follow_up',
    'invoice',
    'payment',
    'expense',
    'complaint',
    'target',
    'user',
    'team',
    'attendance',
    'settings',
    'tracking',
  ];

  Future<void> _export() async {
    try {
      final csv = await ref.read(adminToolsRepositoryProvider).exportAudit(_query.filters);
      if (!mounted) return;
      final rows = '\n'.allMatches(csv).length;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Audit export ($rows rows)'),
          content: SizedBox(
            width: 640,
            height: 360,
            child: SingleChildScrollView(child: SelectableText(csv, style: AppTextStyles.caption)),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csv));
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) showFsSnackBar(context, 'CSV copied', kind: FsSnackKind.success);
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy CSV'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) showFsError(context, e);
    }
  }

  DateTime? _date(String key) => DateTime.tryParse(_query.filters[key] ?? '');

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final from = _date('from'), to = _date('to');
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      initialDateRange: from != null && to != null ? DateTimeRange(start: from, end: to) : null,
    );
    if (range == null || !mounted) return;
    _show(_query.withFilters({'from': isoDate(range.start), 'to': isoDate(range.end)}));
  }

  @override
  Widget build(BuildContext context) {
    final actions = ref.watch(auditActionsProvider).value ?? const [];
    final from = _date('from'), to = _date('to');
    final day = DateFormat('d MMM');
    final range = from == null || to == null
        ? 'Any date'
        : '${day.format(from)} – ${day.format(to)}';

    return MainShellLayout(
      title: 'Audit Trail',
      maxContentWidth: ContentWidth.dashboard,
      actions: [
        IconButton(tooltip: 'Export CSV', onPressed: _export, icon: const Icon(Icons.download)),
      ],
      body: Column(
        children: [
          FsListToolbar(
            filters: Padding(
              padding: EdgeInsets.symmetric(horizontal: ScreenSize.of(context).pagePadding),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FsFilterDropdown<String?>(
                    value: _query.filters['action'],
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Any action')),
                      for (final a in actions)
                        DropdownMenuItem(value: a, child: Text(FsStatusBadge.humanize(a))),
                    ],
                    onChanged: (action) => _show(_query.withFilters({'action': action})),
                  ),
                  FsFilterDropdown<String?>(
                    value: _query.filters['entity_type'],
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Any record type')),
                      for (final t in _entityTypes)
                        DropdownMenuItem(value: t, child: Text(FsStatusBadge.humanize(t))),
                    ],
                    onChanged: (type) => _show(_query.withFilters({'entity_type': type})),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickRange,
                    icon: const Icon(Icons.date_range, size: 18),
                    label: Text(range),
                  ),
                  if (_query.filters.isNotEmpty)
                    TextButton(
                      onPressed: () => _show(const PageQuery()),
                      child: const Text('Clear'),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: FsPagedList<AuditEntry>(
              provider: auditPageProvider,
              query: _query,
              onQuery: _show,
              what: 'entries',
              gap: AppSpacing.sm,
              empty: const FsEmptyState(
                icon: Icons.history,
                title: 'No entries yet',
                message: 'Changes people make are recorded here.',
              ),
              itemBuilder: (entry) => AuditEntryTile(entry: entry),
            ),
          ),
        ],
      ),
    );
  }
}

/// One audit entry; tap to see the before/after values.
class AuditEntryTile extends StatelessWidget {
  final AuditEntry entry;
  final bool showEntity;

  const AuditEntryTile({super.key, required this.entry, this.showEntity = true});

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final who = e.actorName ?? 'System';
    return Padding(
      padding: EdgeInsets.only(bottom: showEntity ? 0 : AppSpacing.sm),
      child: FsCard.flat(
        padding: const EdgeInsets.all(AppSpacing.md),
        onTap: () => _showDetail(context),
        child: Row(
          children: [
            FsIconBadge(icon: Icons.history, tone: _toneFor(e.action), size: 34),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(FsStatusBadge.humanize(e.action), style: AppTextStyles.titleSmall),
                  Text(
                    [
                      who,
                      if (e.actorRole != null) FsStatusBadge.humanize(e.actorRole!),
                      if (showEntity) FsStatusBadge.humanize(e.entityType),
                      if (e.createdAt != null) _when.format(e.createdAt!),
                    ].join(' • '),
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    const encoder = JsonEncoder.withIndent('  ');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(FsStatusBadge.humanize(entry.action)),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${entry.actorName ?? 'System'} on '
                  '${entry.createdAt != null ? _when.format(entry.createdAt!) : 'unknown time'}',
                  style: AppTextStyles.bodySecondary,
                ),
                Text('${entry.entityType} ${entry.entityId ?? ''}', style: AppTextStyles.caption),
                if (entry.requestId != null)
                  Text('Request ${entry.requestId}', style: AppTextStyles.caption),
                if (entry.oldValues != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('Before', style: AppTextStyles.titleSmall),
                  SelectableText(encoder.convert(entry.oldValues), style: AppTextStyles.caption),
                ],
                if (entry.newValues != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('After', style: AppTextStyles.titleSmall),
                  SelectableText(encoder.convert(entry.newValues), style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }
}

/// A record's history (customer profile and similar). Visible to anyone who can see the record;
/// phone numbers are masked for non-administrators by the server.
class EntityHistoryList extends ConsumerWidget {
  final String entityType;
  final String entityId;

  const EntityHistoryList({super.key, required this.entityType, required this.entityId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (entityType, entityId);
    final async = ref.watch(entityHistoryProvider(key));
    return FsAsyncView<List<AuditEntry>>(
      value: async,
      what: 'history',
      onRetry: () => ref.invalidate(entityHistoryProvider(key)),
      loading: const FsSkeletonBox(height: 80),
      isEmpty: (l) => l.isEmpty,
      empty: Text('No recorded changes yet.', style: AppTextStyles.bodySecondary),
      data: (entries) => FsLocalPages<AuditEntry>(
        items: entries,
        builder: (_, shown) =>
            Column(children: [for (final e in shown) AuditEntryTile(entry: e, showEntity: false)]),
      ),
    );
  }
}
