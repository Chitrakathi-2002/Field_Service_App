import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../network/paging.dart';
import '../theme/app_colors.dart';
import '../theme/app_icon_size.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// The page numbers to offer: the first, the last and those around [page]. Null is a gap.
/// Always the same number of entries for a given [count], so the buttons do not move about.
List<int?> pageNumbers(int page, int count) {
  if (count <= 7) return [for (var i = 1; i <= count; i++) i];
  if (page <= 4) return [1, 2, 3, 4, 5, null, count];
  if (page >= count - 3) return [1, null, for (var i = count - 4; i <= count; i++) i];
  return [1, null, page - 1, page, page + 1, null, count];
}

/// "16–30 of 434" with numbered page buttons. The buttons are left out when everything fits on
/// one page.
class FsPager extends StatelessWidget {
  final int page;
  final int total;
  final ValueChanged<int> onPage;

  const FsPager({super.key, required this.page, required this.total, required this.onPage});

  /// Room a floating button above the bar has to keep free.
  static const double height = 72;

  @override
  Widget build(BuildContext context) {
    if (total <= 0) return const SizedBox.shrink();
    final count = pageCountFor(total);
    final first = (page - 1) * kPageSize + 1;
    final last = math.min(page * kPageSize, total);
    final range = Text(
      'Showing ${first == last ? '$first' : '$first–$last'} of $total',
      style: AppTextStyles.caption,
    );
    if (count == 1) return range;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Seven numbers and two arrows, on the narrowest phone too.
        final width = math.min(40.0, constraints.maxWidth / 9);
        final buttons = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PageButton(
              width: width,
              label: 'Previous page',
              onPressed: page > 1 ? () => onPage(page - 1) : null,
              child: const Icon(Icons.chevron_left, size: AppIconSize.lg),
            ),
            for (final n in pageNumbers(page, count))
              n == null
                  ? SizedBox(
                      width: width,
                      child: const Text(
                        '…',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySecondary,
                      ),
                    )
                  : _PageButton(
                      width: width,
                      label: 'Page $n of $count',
                      selected: n == page,
                      onPressed: n == page ? null : () => onPage(n),
                      child: Text('$n'),
                    ),
            _PageButton(
              width: width,
              label: 'Next page',
              onPressed: page < count ? () => onPage(page + 1) : null,
              child: const Icon(Icons.chevron_right, size: AppIconSize.lg),
            ),
          ],
        );
        return constraints.maxWidth < 560
            ? Column(mainAxisSize: MainAxisSize.min, children: [range, buttons])
            : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [range, buttons]);
      },
    );
  }
}

class _PageButton extends StatelessWidget {
  final double width;
  final String label;
  final bool selected;
  final VoidCallback? onPressed;
  final Widget child;

  const _PageButton({
    required this.width,
    required this.label,
    this.selected = false,
    required this.onPressed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.white
        : onPressed == null
        ? AppColors.textHint
        : AppColors.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadius.smAll,
        child: SizedBox(
          width: width,
          height: 40,
          child: Center(
            child: Container(
              width: math.min(34, width - 2),
              height: 34,
              alignment: Alignment.center,
              decoration: selected
                  ? const BoxDecoration(color: AppColors.primary, borderRadius: AppRadius.smAll)
                  : null,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: IconTheme.merge(
                  data: IconThemeData(color: color),
                  child: DefaultTextStyle(
                    style: AppTextStyles.label.copyWith(color: color),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows a list that is already complete on the device (the members of one team, say) a page at
/// a time, with the same pager as the lists read from the server.
class FsLocalPages<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(BuildContext context, List<T> items) builder;

  const FsLocalPages({super.key, required this.items, required this.builder});

  @override
  State<FsLocalPages<T>> createState() => _FsLocalPagesState<T>();
}

class _FsLocalPagesState<T> extends State<FsLocalPages<T>> {
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final total = widget.items.length;
    if (total <= kPageSize) return widget.builder(context, widget.items);
    // The list may have become shorter since the page was chosen.
    final page = math.min(_page, pageCountFor(total));
    final start = (page - 1) * kPageSize;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.builder(context, widget.items.sublist(start, math.min(start + kPageSize, total))),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: FsPager(page: page, total: total, onPage: (p) => setState(() => _page = p)),
        ),
      ],
    );
  }
}
