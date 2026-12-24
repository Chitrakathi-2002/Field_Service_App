import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_loader.dart';
import '../../auth/data/auth_models.dart';
import '../data/team_repository.dart';

/// Lets a supervisor or administrator choose who looks after a customer or lead.
class AssigneeField extends ConsumerWidget {
  /// The chosen person's id; [currentName] labels someone who is no longer in the list.
  final String? value;
  final String? currentName;
  final ValueChanged<String?> onChanged;

  const AssigneeField({super.key, required this.value, this.currentName, required this.onChanged});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final people = ref.watch(peopleProvider);
    if (people.hasError && !people.hasValue) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => ref.invalidate(peopleProvider),
          child: const Text("Couldn't load your team. Try again"),
        ),
      );
    }
    final all = people.value;
    if (all == null) return const FsLoader();
    final known = all.any((p) => p.id == value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FsDropdownField<String>(
          label: 'Assigned to',
          value: known || currentName != null ? value : null,
          items: [
            if (!known && value != null && currentName != null)
              DropdownMenuItem(value: value, child: Text(currentName!)),
            for (final p in all)
              DropdownMenuItem(
                value: p.id,
                child: Text(
                  p.role == UserRole.salesSupervisor ? '${p.name} (Supervisor)' : p.name,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: onChanged,
          validator: Validators.chosen('Choose who looks after this'),
        ),
        const SizedBox(height: AppSpacing.xs),
        const Text(
          'It moves to their list, and they get a notification.',
          style: AppTextStyles.caption,
        ),
      ],
    );
  }
}
