import 'package:flutter/material.dart';

import '../layout/breakpoints.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Section heading with an optional trailing action ("View all").
class FsSectionHeader extends StatelessWidget {
  final String title;
  final Widget? action;

  const FsSectionHeader(this.title, {super.key, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md - 2),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppTextStyles.titleMedium)),
          ?action,
        ],
      ),
    );
  }
}

/// Search input for list screens.
class FsSearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;

  const FsSearchField({super.key, required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: AppTextStyles.inputText,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        fillColor: AppColors.surface,
        prefixIcon: const Icon(Icons.search, size: 20),
        isDense: true,
      ),
    );
  }
}

/// A horizontally scrolling row of single-choice filter chips.
class FsFilterChips<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  const FsFilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final pad = ScreenSize.of(context).pagePadding;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: pad, vertical: AppSpacing.xs),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, i) {
          final (value, label) = options[i];
          return ChoiceChip(
            label: Text(label),
            selected: value == selected,
            showCheckmark: false,
            onSelected: (_) => onSelected(value),
          );
        },
      ),
    );
  }
}

/// Toolbar area above a list: search plus optional filters, aligned to the page padding.
class FsListToolbar extends StatelessWidget {
  final Widget? search;
  final Widget? filters;

  const FsListToolbar({super.key, this.search, this.filters});

  @override
  Widget build(BuildContext context) {
    final pad = ScreenSize.of(context).pagePadding;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (search != null)
          Padding(
            padding: EdgeInsets.fromLTRB(pad, AppSpacing.md, pad, AppSpacing.xs),
            child: search,
          )
        else
          const SizedBox(height: AppSpacing.sm),
        ?filters,
        const SizedBox(height: AppSpacing.xs),
      ],
    );
  }
}

/// Padding for list bodies, matched to the window size class.
EdgeInsets fsListPadding(BuildContext context, {bool hasFab = false}) {
  final pad = ScreenSize.of(context).pagePadding;
  // Leave room under the last card so an extended FAB never covers it.
  return EdgeInsets.fromLTRB(pad, AppSpacing.sm, pad, hasFab ? 96 : pad);
}
