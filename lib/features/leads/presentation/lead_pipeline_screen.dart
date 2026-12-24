import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/formatting/money.dart';
import '../../../core/network/json.dart';
import '../../../core/network/paging.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_paged_list.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../../team/presentation/assignee_field.dart';
import '../data/lead_repository.dart';

const _sources = {
  'referral': 'Referral',
  'walk_in': 'Walk-in',
  'cold_call': 'Cold call',
  'website': 'Website',
  'exhibition': 'Exhibition',
  'existing_customer': 'Existing customer',
  'other': 'Other',
};

final _dateFmt = DateFormat('d MMM yyyy');

FsTone _bandTone(String? band) => switch (band) {
  'hot' => FsTone.danger,
  'warm' => FsTone.warning,
  'cold' => FsTone.info,
  _ => FsTone.neutral,
};

class LeadPipelineScreen extends ConsumerStatefulWidget {
  const LeadPipelineScreen({super.key});

  @override
  ConsumerState<LeadPipelineScreen> createState() => _LeadPipelineScreenState();
}

class _LeadPipelineScreenState extends ConsumerState<LeadPipelineScreen> {
  PageQuery _query = const PageQuery(filters: {'sort': 'score'});

  // Current API stages. M3 replaces them with the approved 7-stage pipeline.
  static const _stages = ['new', 'sample_given', 'trial_running', 'converted', 'lost'];

  static FsTone _tone(String stage) => switch (stage) {
    'converted' => FsTone.success,
    'lost' => FsTone.danger,
    'new' => FsTone.info,
    _ => FsTone.warning,
  };

  void _show(PageQuery query) => setState(() => _query = query);

  void _refresh() => ref.invalidate(leadsListProvider);

  @override
  Widget build(BuildContext context) {
    final sort = _query.filters['sort']!;
    final me = ref.watch(authProvider).value;
    return MainShellLayout(
      title: 'Lead Pipeline',
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Sort',
          icon: const Icon(Icons.sort),
          initialValue: sort,
          onSelected: (v) => _show(_query.withFilters({'sort': v})),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'score', child: Text('Best leads first (score)')),
            PopupMenuItem(value: 'created', child: Text('Newest first')),
          ],
        ),
      ],
      fabLift: FsPager.height,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showLeadDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Lead'),
      ),
      body: Column(
        children: [
          FsListToolbar(
            search: FsSearchField(
              hint: 'Search company, contact, phone...',
              value: _query.search,
              onChanged: (text) => _show(_query.withSearch(text)),
            ),
            filters: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FsFilterChips<String?>(
                  options: [
                    (null, 'All'),
                    for (final st in _stages) (st, FsStatusBadge.humanize(st)),
                  ],
                  selected: _query.filters['status'],
                  onSelected: (stage) => _show(_query.withFilters({'status': stage})),
                ),
                const SizedBox(height: AppSpacing.sm),
                FsFilterChips<String?>(
                  options: const [
                    (null, 'Any score'),
                    ('hot', 'Hot'),
                    ('warm', 'Warm'),
                    ('cold', 'Cold'),
                  ],
                  selected: _query.filters['band'],
                  onSelected: (band) => _show(_query.withFilters({'band': band})),
                ),
              ],
            ),
          ),
          Expanded(
            child: FsPagedList<LeadModel>(
              provider: leadsListProvider,
              query: _query,
              onQuery: _show,
              unfiltered: PageQuery(filters: {'sort': sort}),
              what: 'leads',
              hasFab: true,
              empty: const FsEmptyState(
                icon: Icons.filter_alt_outlined,
                title: 'No leads yet',
                message: 'Use "Add Lead" to start tracking a prospect.',
              ),
              itemBuilder: (lead) {
                final value = lead.dealValue;
                return FsListCard(
                  onTap: () => _showLeadSheet(context, lead),
                  leading: lead.score == null
                      ? FsIconBadge(icon: Icons.trending_up, tone: _tone(lead.status))
                      : _ScoreBadge(score: lead.score!, band: lead.scoreBand),
                  title: lead.companyName,
                  subtitle: [
                    lead.contactPerson,
                    lead.phone,
                    if (value != null && value > 0) formatInr(value),
                  ].join(' • '),
                  detail: lead.userId != me?.id && lead.userName != null
                      ? 'Assigned to ${lead.userName}'
                      : null,
                  trailing: FsStatusBadge(
                    label: FsStatusBadge.humanize(lead.status),
                    tone: _tone(lead.status),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showLeadSheet(BuildContext context, LeadModel lead) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(lead.companyName, style: AppTextStyles.titleMedium),
              Text(
                [
                  if (lead.userName != null) 'Assigned to ${lead.userName}',
                  if (lead.source != null) 'Source: ${_sources[lead.source] ?? lead.source}',
                  if (lead.expectedCloseDate != null)
                    'Expected close ${_dateFmt.format(lead.expectedCloseDate!)}',
                ].join(' • '),
                style: AppTextStyles.caption,
              ),
              if (lead.score != null) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    _ScoreBadge(score: lead.score!, band: lead.scoreBand),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      '${FsStatusBadge.humanize(lead.scoreBand ?? '')} lead',
                      style: AppTextStyles.titleSmall,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Why this score', style: AppTextStyles.label),
                for (final f in lead.scoreFactors)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 44,
                          child: Text(
                            f.points > 0 ? '+${f.points}' : '${f.points}',
                            style: AppTextStyles.label.copyWith(
                              color: f.points >= 0 ? AppColors.successDark : AppColors.error,
                            ),
                          ),
                        ),
                        Expanded(child: Text(f.label, style: AppTextStyles.body)),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Text('Move to stage', style: AppTextStyles.label),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final stage in _stages)
                    ChoiceChip(
                      label: Text(FsStatusBadge.humanize(stage)),
                      selected: lead.status == stage,
                      onSelected: (_) async {
                        Navigator.pop(ctx);
                        try {
                          await ref.read(leadRepositoryProvider).updateStage(lead.id, stage);
                          _refresh();
                        } catch (e) {
                          if (context.mounted) showFsError(context, e);
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showLeadDialog(context, existing: lead);
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit details'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _scheduleFollowUp(context, lead);
                    },
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: const Text('Schedule follow-up'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _scheduleFollowUp(BuildContext context, LeadModel lead) async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 11, minute: 0),
    );
    if (time == null || !context.mounted) return;
    final objectiveCtrl = TextEditingController(text: 'Follow up with ${lead.contactPerson}');
    var type = 'call';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Follow-up on ${_dateFmt.format(day)} at ${time.format(ctx)}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FsDropdownField<String>(
                label: 'Type',
                value: type,
                items: const [
                  DropdownMenuItem(value: 'call', child: Text('Call')),
                  DropdownMenuItem(value: 'visit', child: Text('Visit')),
                  DropdownMenuItem(value: 'sample', child: Text('Sample')),
                ],
                onChanged: (v) => setState(() => type = v ?? 'call'),
              ),
              const SizedBox(height: AppSpacing.sm),
              FsTextField(label: 'Objective', controller: objectiveCtrl),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Schedule')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(leadRepositoryProvider)
          .scheduleFollowUp(
            leadId: lead.id,
            type: type,
            when: DateTime(day.year, day.month, day.day, time.hour, time.minute),
            objective: objectiveCtrl.text.trim().length >= 2
                ? objectiveCtrl.text.trim()
                : 'Follow up',
          );
      _refresh();
      if (context.mounted) {
        showFsSnackBar(context, 'Follow-up scheduled', kind: FsSnackKind.success);
      }
    } catch (e) {
      if (context.mounted) showFsError(context, e);
    }
  }

  /// Adds a lead, or edits one when [existing] is given.
  Future<void> _showLeadDialog(BuildContext context, {LeadModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final companyCtrl = TextEditingController(text: existing?.companyName ?? '');
    final contactCtrl = TextEditingController(text: existing?.contactPerson ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    final valueCtrl = TextEditingController(
      text: existing?.dealValue != null ? existing!.dealValue!.toStringAsFixed(0) : '',
    );
    var segment = existing?.segment ?? 'garment';
    var source = existing?.source;
    var closeDate = existing?.expectedCloseDate;
    final me = ref.read(authProvider).value;
    final isManager = me != null && me.role != UserRole.fieldSalesExecutive;
    // As for customers: an administrator must choose someone.
    var assigneeId = existing?.userId ?? (me?.role == UserRole.salesSupervisor ? me?.id : null);
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add Sales Lead' : 'Edit Lead'),
          content: FsDialogForm(
            formKey: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsTextField(
                  label: 'Company Name',
                  hint: 'Metro Apparels',
                  controller: companyCtrl,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                FsTextField(
                  label: 'Contact Person',
                  hint: 'Suresh',
                  controller: contactCtrl,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                FsTextField(
                  label: 'Phone',
                  hint: '9822223333',
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().length < 10) ? 'Min 10 digits' : null,
                ),
                if (existing == null) ...[
                  const SizedBox(height: AppSpacing.sm + 2),
                  FsDropdownField<String>(
                    label: 'Segment',
                    value: segment,
                    items: const [
                      DropdownMenuItem(value: 'garment', child: Text('Garment')),
                      DropdownMenuItem(value: 'exporter', child: Text('Exporter')),
                      DropdownMenuItem(value: 'dealer', child: Text('Dealer')),
                      DropdownMenuItem(value: 'd2c', child: Text('D2C')),
                    ],
                    onChanged: (v) => setState(() => segment = v ?? 'garment'),
                  ),
                ],
                if (isManager) ...[
                  const SizedBox(height: AppSpacing.sm + 2),
                  AssigneeField(
                    value: assigneeId,
                    currentName: existing?.userName,
                    onChanged: (id) => setState(() => assigneeId = id),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm + 2),
                FsTextField(
                  label: 'Deal value in ₹ (optional)',
                  hint: '250000',
                  controller: valueCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                FsDropdownField<String?>(
                  label: 'Source (optional)',
                  value: source,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Not recorded')),
                    for (final e in _sources.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => setState(() => source = v),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        closeDate == null
                            ? 'No expected close date'
                            : 'Expected close ${_dateFmt.format(closeDate!)}',
                        style: AppTextStyles.bodySecondary,
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: closeDate ?? now.add(const Duration(days: 30)),
                          firstDate: DateTime(now.year - 1),
                          lastDate: DateTime(now.year + 3),
                        );
                        if (picked != null) setState(() => closeDate = picked);
                      },
                      child: Text(closeDate == null ? 'Set date' : 'Change'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                FsTextField(
                  label: 'Notes',
                  hint: 'Estimated monthly demand...',
                  controller: notesCtrl,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            SizedBox(
              width: 110,
              child: FsButton(
                text: 'Save',
                isLoading: saving,
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  setState(() => saving = true);
                  final value = int.tryParse(valueCtrl.text.trim());
                  final notes = notesCtrl.text.trim();
                  final payload = <String, dynamic>{
                    'company_name': companyCtrl.text.trim(),
                    'contact_person': contactCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'deal_value': value,
                    'source': source,
                    'expected_close_date': closeDate == null ? null : isoDate(closeDate!),
                    'notes': notes.isEmpty ? null : notes,
                    if (isManager && assigneeId != existing?.userId) 'assigned_user_id': assigneeId,
                  };
                  try {
                    final repo = ref.read(leadRepositoryProvider);
                    if (existing == null) {
                      payload.removeWhere((_, v) => v == null);
                      await repo.createLead({...payload, 'segment': segment});
                    } else {
                      await repo.updateLead(existing.id, payload);
                    }
                    _refresh();
                    if (!ctx.mounted) return;
                    showFsSnackBar(
                      ctx,
                      existing == null ? 'Lead added' : 'Lead updated',
                      kind: FsSnackKind.success,
                    );
                    Navigator.pop(ctx);
                  } catch (e) {
                    setState(() => saving = false);
                    if (ctx.mounted) showFsError(ctx, e);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The lead's 0–100 score in its band colour.
class _ScoreBadge extends StatelessWidget {
  final int score;
  final String? band;

  const _ScoreBadge({required this.score, required this.band});

  @override
  Widget build(BuildContext context) {
    final tone = _bandTone(band);
    return Tooltip(
      message: '${FsStatusBadge.humanize(band ?? 'unscored')} lead, score $score of 100',
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: tone.background, borderRadius: AppRadius.mdAll),
        child: Text('$score', style: AppTextStyles.label.copyWith(color: tone.foreground)),
      ),
    );
  }
}
