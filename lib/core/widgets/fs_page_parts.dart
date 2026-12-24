import 'dart:async';

import 'package:flutter/material.dart';

import '../layout/breakpoints.dart';
import '../theme/app_colors.dart';
import '../theme/app_icon_size.dart';
import '../theme/app_radius.dart';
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
      padding: const EdgeInsets.only(bottom: AppSpacing.smPlus),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppTextStyles.titleMedium)),
          ?action,
        ],
      ),
    );
  }
}

/// Search input for list screens. Reports the text once typing pauses, because every report is
/// a request to the server.
class FsSearchField extends StatefulWidget {
  final String hint;

  /// The search in use. When the screen clears it, the field empties too.
  final String value;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  const FsSearchField({
    super.key,
    required this.hint,
    required this.value,
    required this.onChanged,
    this.autofocus = false,
  });

  @override
  State<FsSearchField> createState() => _FsSearchFieldState();
}

class _FsSearchFieldState extends State<FsSearchField> {
  late final _controller = TextEditingController(text: widget.value);
  Timer? _pause;

  @override
  void didUpdateWidget(FsSearchField old) {
    super.didUpdateWidget(old);
    // Only a change made by the screen; text still being typed is left alone.
    if (widget.value != old.value && widget.value.isEmpty && _pause?.isActive != true) {
      _controller.clear();
    }
  }

  @override
  void dispose() {
    _pause?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _report() {
    _pause?.cancel();
    final text = _controller.text.trim();
    if (text != widget.value) widget.onChanged(text);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      autofocus: widget.autofocus,
      maxLength: 100,
      onChanged: (_) {
        _pause?.cancel();
        _pause = Timer(const Duration(milliseconds: 350), _report);
      },
      onSubmitted: (_) => _report(),
      style: AppTextStyles.inputText,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: widget.hint,
        counterText: '',
        fillColor: AppColors.surface,
        prefixIcon: const Icon(Icons.search, size: AppIconSize.md),
        suffixIcon: ValueListenableBuilder(
          valueListenable: _controller,
          builder: (_, text, _) => text.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close, size: AppIconSize.sm),
                  onPressed: () {
                    _controller.clear();
                    _report();
                  },
                ),
        ),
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

  /// Adds the page padding on both sides. Turn off inside a parent that is already padded.
  final bool padded;

  const FsFilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.padded = true,
  });

  @override
  Widget build(BuildContext context) {
    final pad = padded ? ScreenSize.of(context).pagePadding : 0.0;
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

/// A compact dropdown for filter rows, outlined like the buttons and chips next to it.
class FsFilterDropdown<T> extends StatelessWidget {
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const FsFilterDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsets.only(left: AppSpacing.md, right: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          menuMaxHeight: 420,
          style: AppTextStyles.inputText,
          dropdownColor: AppColors.surface,
          borderRadius: AppRadius.mdAll,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
        ),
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
