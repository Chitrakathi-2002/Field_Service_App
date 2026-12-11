import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../dashboard/application/dashboard_provider.dart';
import '../application/admin_providers.dart';

class AssignSupervisorScreen extends ConsumerStatefulWidget {
  final String? preselectedExecutiveId;

  const AssignSupervisorScreen({super.key, this.preselectedExecutiveId});

  @override
  ConsumerState<AssignSupervisorScreen> createState() => _AssignSupervisorScreenState();
}

class _AssignSupervisorScreenState extends ConsumerState<AssignSupervisorScreen> {
  String? _selectedExecutiveId;
  String? _selectedSupervisorId;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedExecutiveId = widget.preselectedExecutiveId;
  }

  Future<void> _confirmAssignment() async {
    if (_selectedExecutiveId == null || _selectedSupervisorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both an Executive and a Supervisor.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref.read(adminRepositoryProvider).assignExecutiveToSupervisor(
            executiveId: _selectedExecutiveId!,
            supervisorId: _selectedSupervisorId!,
          );
      ref.invalidate(adminExecutivesProvider);
      ref.invalidate(adminSupervisorsProvider);
      ref.invalidate(adminDashboardProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Supervisor assigned successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
      context.go('/admin/executives');
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      final msg = e is ApiException ? e.message : 'Unable to assign supervisor.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final executivesAsync = ref.watch(adminExecutivesProvider);
    final supervisorsAsync = ref.watch(adminSupervisorsProvider);

    return MainShellLayout(
      title: 'Assign Supervisor',
      currentNavIndex: 2,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: executivesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Text(err is ApiException ? err.message : 'Failed to load executives'),
          ),
          data: (executives) => supervisorsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(
              child: Text(err is ApiException ? err.message : 'Failed to load supervisors'),
            ),
            data: (supervisors) {
              if (executives.isEmpty || supervisors.isEmpty) {
                return FsCard(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      executives.isEmpty
                          ? 'No Field Sales Executives available to assign.'
                          : 'No Sales Supervisors available for assignment.',
                      style: AppTextStyles.body,
                    ),
                  ),
                );
              }

              _selectedExecutiveId ??= executives.first.id;
              _selectedSupervisorId ??= supervisors.first.id;

              return SingleChildScrollView(
                child: FsCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Executive-to-Supervisor Assignment', style: AppTextStyles.titleMedium),
                      const SizedBox(height: 6),
                      const Text(
                        'An Executive can have only one active Supervisor at a time. '
                        'Reassigning preserves full assignment history.',
                        style: AppTextStyles.bodySecondary,
                      ),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedExecutiveId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Select Field Sales Executive',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: executives
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.id,
                                child: Text(
                                  '${e.fullName} (${e.assignedSupervisorName ?? 'Unassigned'})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) => setState(() => _selectedExecutiveId = val),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedSupervisorId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Select Sales Supervisor',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: supervisors
                            .map(
                              (s) => DropdownMenuItem(
                                value: s.id,
                                child: Text(
                                  '${s.fullName} (${s.assignedExecutivesCount} executives)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) => setState(() => _selectedSupervisorId = val),
                      ),
                      const SizedBox(height: 24),
                      FsButton(
                        text: 'CONFIRM ASSIGNMENT',
                        isLoading: _submitting,
                        onPressed: _confirmAssignment,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
