import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../data/lead_repository.dart';

class LeadPipelineScreen extends ConsumerStatefulWidget {
  const LeadPipelineScreen({super.key});

  @override
  ConsumerState<LeadPipelineScreen> createState() => _LeadPipelineScreenState();
}

class _LeadPipelineScreenState extends ConsumerState<LeadPipelineScreen> {
  String _stageFilter = 'all';

  // Current API stages. M3 replaces them with the approved 7-stage pipeline.
  static const _stages = ['new', 'sample_given', 'trial_running', 'converted', 'lost'];

  static FsTone _tone(String stage) => switch (stage) {
    'converted' => FsTone.success,
    'lost' => FsTone.danger,
    'new' => FsTone.info,
    _ => FsTone.warning,
  };

  @override
  Widget build(BuildContext context) {
    final leadsAsync = ref.watch(leadsListProvider);

    return MainShellLayout(
      title: 'Lead Pipeline',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddLeadDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Lead'),
      ),
      body: Column(
        children: [
          FsListToolbar(
            filters: FsFilterChips<String>(
              options: [('all', 'All'), for (final st in _stages) (st, FsStatusBadge.humanize(st))],
              selected: _stageFilter,
              onSelected: (st) => setState(() => _stageFilter = st),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(leadsListProvider.future),
              child: FsAsyncView<List<LeadModel>>(
                value: leadsAsync,
                what: 'leads',
                onRetry: () => ref.invalidate(leadsListProvider),
                data: (leads) {
                  final filtered = _stageFilter == 'all'
                      ? leads
                      : leads.where((l) => l.status == _stageFilter).toList();
                  if (filtered.isEmpty) {
                    return FsScrollableFill(
                      child: _stageFilter == 'all'
                          ? const FsEmptyState(
                              icon: Icons.filter_alt_outlined,
                              title: 'No leads yet',
                              message: 'Use "Add Lead" to start tracking a prospect.',
                            )
                          : FsEmptyState(
                              icon: Icons.filter_alt_off_outlined,
                              title: 'No leads in this stage',
                              message:
                                  'Nothing is at "${FsStatusBadge.humanize(_stageFilter)}" right now.',
                            ),
                    );
                  }
                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: fsListPadding(context, hasFab: true),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final lead = filtered[index];
                      return FsListCard(
                        onTap: () => _showStageSheet(context, lead),
                        leading: FsIconBadge(icon: Icons.trending_up, tone: _tone(lead.status)),
                        title: lead.companyName,
                        subtitle: '${lead.contactPerson} • ${lead.phone}',
                        trailing: FsStatusBadge(
                          label: FsStatusBadge.humanize(lead.status),
                          tone: _tone(lead.status),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showStageSheet(BuildContext context, LeadModel lead) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Move ${lead.companyName} to', style: AppTextStyles.titleMedium),
              const SizedBox(height: AppSpacing.md),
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
                          ref.invalidate(leadsListProvider);
                        } catch (e) {
                          if (context.mounted) showFsError(context, e);
                        }
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddLeadDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final companyCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var segment = 'garment';
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Sales Lead'),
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
                  try {
                    await ref.read(leadRepositoryProvider).createLead({
                      'company_name': companyCtrl.text.trim(),
                      'contact_person': contactCtrl.text.trim(),
                      'phone': phoneCtrl.text.trim(),
                      'segment': segment,
                      if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
                    });
                    ref.invalidate(leadsListProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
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
