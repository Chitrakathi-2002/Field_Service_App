import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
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

  static const _stages = ['all', 'new', 'sample_given', 'trial_running', 'converted', 'lost'];

  @override
  Widget build(BuildContext context) {
    final leadsAsync = ref.watch(leadsListProvider);

    return MainShellLayout(
      title: 'Lead Pipeline',
      currentNavIndex: 0,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddLeadDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Lead'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: _stages.map((st) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(st.replaceAll('_', ' ').toUpperCase()),
                    selected: _stageFilter == st,
                    onSelected: (_) => setState(() => _stageFilter = st),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(leadsListProvider.future),
              child: leadsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Text(
                    err is ApiException ? err.message : 'Failed to load leads',
                    style: AppTextStyles.body.copyWith(color: AppColors.error),
                  ),
                ),
                data: (leads) {
                  final filtered = _stageFilter == 'all'
                      ? leads
                      : leads.where((l) => l.status == _stageFilter).toList();
                  if (filtered.isEmpty) {
                    return const Center(child: Text('No leads in this stage.'));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final lead = filtered[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _showStageSheet(context, lead),
                          child: FsCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(lead.companyName, style: AppTextStyles.titleSmall),
                                      Text(
                                        '${lead.contactPerson} • ${lead.phone}',
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                    ],
                                  ),
                                ),
                                Chip(
                                  label: Text(lead.status.replaceAll('_', ' ').toUpperCase()),
                                  backgroundColor: AppColors.accentLight,
                                ),
                              ],
                            ),
                          ),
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
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Update Stage • ${lead.companyName}', style: AppTextStyles.titleMedium),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['new', 'sample_given', 'trial_running', 'converted', 'lost']
                    .map(
                      (stage) => ChoiceChip(
                        label: Text(stage.replaceAll('_', ' ').toUpperCase()),
                        selected: lead.status == stage,
                        onSelected: (_) async {
                          Navigator.pop(ctx);
                          await ref.read(leadRepositoryProvider).updateStage(lead.id, stage);
                          ref.invalidate(leadsListProvider);
                        },
                      ),
                    )
                    .toList(),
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
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FsTextField(
                    label: 'Company Name',
                    hint: 'Metro Apparels',
                    controller: companyCtrl,
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  FsTextField(
                    label: 'Contact Person',
                    hint: 'Suresh',
                    controller: contactCtrl,
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  FsTextField(
                    label: 'Phone',
                    hint: '9822223333',
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().length < 10) ? 'Min 10 digits' : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: segment,
                    decoration: const InputDecoration(
                      labelText: 'Segment',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'garment', child: Text('Garment')),
                      DropdownMenuItem(value: 'exporter', child: Text('Exporter')),
                      DropdownMenuItem(value: 'dealer', child: Text('Dealer')),
                      DropdownMenuItem(value: 'd2c', child: Text('D2C')),
                    ],
                    onChanged: (v) => setState(() => segment = v ?? 'garment'),
                  ),
                  const SizedBox(height: 10),
                  FsTextField(
                    label: 'Notes',
                    hint: 'Estimated monthly demand...',
                    controller: notesCtrl,
                  ),
                ],
              ),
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
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
                      );
                    }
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
