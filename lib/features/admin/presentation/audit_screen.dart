import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_page_parts.dart';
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
  AuditFilter _filter = const AuditFilter();
  int _page = 1;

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
      final csv = await ref.read(adminToolsRepositoryProvider).exportAudit(_filter);
      if (!mounted) return;
      final rows = '\n'.allMatches(csv).length;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Audit export ($rows rows)'),
          content: SizedBox(
            width: 640,
            height: 360,
            child: SingleChildScrollView(
              child: SelectableText(csv, style: AppTextStyles.caption),
            ),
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

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      initialDateRange: _filter.from != null && _filter.to != null
          ? DateTimeRange(start: _filter.from!, end: _filter.to!)
          : null,
    );
    if (range == null) return;
    setState(() {
      _filter = AuditFilter(
        action: _filter.action,
        entityType: _filter.entityType,
        from: range.start,
        to: range.end,
      );
      _page = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final actions = ref.watch(auditActionsProvider).value ?? const [];
    final async = ref.watch(auditPageProvider((_filter, _page)));
    final range = _filter.from == null
        ? 'Any date'
        : '${DateFormat('d MMM').format(_filter.from!)} – ${DateFormat('d MMM').format(_filter.to!)}';

    return MainShellLayout(
      title: 'Audit Trail',
      maxContentWidth: ContentWidth.dashboard,
      actions: [
        IconButton(tooltip: 'Export CSV', onPressed: _export, icon: const Icon(Icons.download)),
      ],
      body: Column(
        children: [
          FsListToolbar(
            filters: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DropdownButton<String?>(
                  value: _filter.action,
                  hint: const Text('Any action'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Any action')),
                    for (final a in actions) DropdownMenuItem(value: a, child: Text(a)),
                  ],
                  onChanged: (v) => setState(() {
                    _filter = AuditFilter(
                      action: v,
                      entityType: _filter.entityType,
                      from: _filter.from,
                      to: _filter.to,
                    );
                    _page = 1;
                  }),
                ),
                DropdownButton<String?>(
                  value: _filter.entityType,
                  hint: const Text('Any record type'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Any record type')),
                    for (final t in _entityTypes)
                      DropdownMenuItem(value: t, child: Text(FsStatusBadge.humanize(t))),
                  ],
                  onChanged: (v) => setState(() {
                    _filter = AuditFilter(
                      action: _filter.action,
                      entityType: v,
                      from: _filter.from,
                      to: _filter.to,
                    );
                    _page = 1;
                  }),
                ),
                OutlinedButton.icon(
                  onPressed: _pickRange,
                  icon: const Icon(Icons.date_range, size: 18),
                  label: Text(range),
                ),
                if (_filter != const AuditFilter())
                  TextButton(
                    onPressed: () => setState(() {
                      _filter = const AuditFilter();
                      _page = 1;
                    }),
                    child: const Text('Clear'),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FsAsyncView<(List<AuditEntry>, int)>(
              value: async,
              what: 'audit entries',
              onRetry: () => ref.invalidate(auditPageProvider((_filter, _page))),
              isEmpty: (r) => r.$1.isEmpty,
              empty: const FsScrollableFill(
                child: FsEmptyState(
                  icon: Icons.history,
                  title: 'No matching entries',
                  message: 'Change the filters to see more.',
                ),
              ),
              data: (result) {
                final (entries, total) = result;
                final pages = (total / 50).ceil();
                return ListView(
                  padding: fsListPadding(context),
                  children: [
                    Text('$total entries', style: AppTextStyles.caption),
                    const SizedBox(height: AppSpacing.sm),
                    for (final e in entries) AuditEntryTile(entry: e),
                    if (pages > 1)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Previous page',
                            onPressed: _page > 1 ? () => setState(() => _page--) : null,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Text('Page $_page of $pages', style: AppTextStyles.label),
                          IconButton(
                            tooltip: 'Next page',
                            onPressed: _page < pages ? () => setState(() => _page++) : null,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                  ],
                );
              },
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
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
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
                Text(
                  '${entry.entityType} ${entry.entityId ?? ''}',
                  style: AppTextStyles.caption,
                ),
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
      data: (entries) => Column(
        children: [for (final e in entries) AuditEntryTile(entry: e, showEntity: false)],
      ),
    );
  }
}
