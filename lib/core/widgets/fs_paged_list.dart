import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../layout/breakpoints.dart';
import '../network/paging.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'fs_feedback.dart';
import 'fs_live_refresh.dart';
import 'fs_page_parts.dart';
import 'fs_pager.dart';
import 'fs_state_views.dart';

/// A list that reads one page at a time: loading, error and empty states, pull to refresh, the
/// rows, and a bar with the page numbers that stays in view below them.
///
/// The screen owns the [query]. The rows on screen stay until the next page has arrived.
class FsPagedList<T> extends ConsumerStatefulWidget {
  final PageProvider<T> provider;
  final PageQuery query;

  /// Called with the query to show next: another page, or the filters cleared.
  final ValueChanged<PageQuery> onQuery;

  /// The query with no search and no filter chosen, when that is not simply empty.
  final PageQuery unfiltered;

  /// Used in messages: "Couldn't load visits", "No matching visits".
  final String what;

  /// Shown when there are no records at all. With a search or filter on, a "no matches" message
  /// is shown instead.
  final Widget empty;
  final Widget Function(T item) itemBuilder;

  /// Puts a heading above the first row of each section. The API must sort by section.
  final String Function(T item)? sectionOf;
  final double gap;
  final EdgeInsets? padding;
  final bool hasFab;

  /// Refreshes what else the screen shows when the list is pulled down.
  final VoidCallback? onRefresh;

  const FsPagedList({
    super.key,
    required this.provider,
    required this.query,
    required this.onQuery,
    this.unfiltered = const PageQuery(),
    required this.what,
    required this.empty,
    required this.itemBuilder,
    this.sectionOf,
    this.gap = AppSpacing.md,
    this.padding,
    this.hasFab = false,
    this.onRefresh,
  });

  @override
  ConsumerState<FsPagedList<T>> createState() => _FsPagedListState<T>();
}

class _FsPagedListState<T> extends ConsumerState<FsPagedList<T>> {
  /// The last page that arrived, and the query it belongs to.
  PagedList<T>? _shown;
  PageQuery? _shownQuery;

  void _goTo(int page) => widget.onQuery(widget.query.toPage(page));

  Future<void> _refresh() async {
    widget.onRefresh?.call();
    try {
      final _ = await ref.refresh(widget.provider(widget.query).future);
    } catch (e) {
      // The rows already on screen stay; say why they are not newer.
      if (mounted && _shownQuery == widget.query) showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.query;
    final value = ref.watch(widget.provider(query));

    final fresh = value.hasValue && !value.hasError ? value.requireValue : null;
    // Records can disappear while a later page is open (approved, merged, filtered out): step
    // back to the page that is now the last one.
    final lastPage = fresh == null ? query.page : pageCountFor(fresh.total);
    final beyondEnd = query.page > lastPage && !value.isLoading;
    if (beyondEnd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.query == query) _goTo(lastPage);
      });
    } else if (fresh != null) {
      _shown = fresh;
      _shownQuery = query;
    }

    final shown = _shown;
    // Reading the same page again may fail (a network blip): the rows on screen stay.
    final failed = value.hasError && _shownQuery != query;
    final waiting = shown != null && _shownQuery != query && !value.hasError;
    final list = Stack(
      children: [
        RefreshIndicator(
          onRefresh: _refresh,
          child: FsAsyncView<PagedList<T>>(
            value: shown == null || failed ? value : AsyncData(shown),
            what: widget.what,
            onRetry: () => ref.invalidate(widget.provider(query)),
            isEmpty: (page) => page.items.isEmpty,
            empty: (_shownQuery ?? query).toPage(1) == widget.unfiltered
                ? widget.empty
                : FsEmptyState(
                    icon: Icons.search_off,
                    title: 'No matching ${widget.what}',
                    message: 'Try a different search or filter.',
                    actionLabel: 'Clear filters',
                    actionIcon: Icons.filter_alt_off_outlined,
                    onAction: () => widget.onQuery(widget.unfiltered),
                  ),
            data: _rows,
          ),
        ),
        if (waiting)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 2, semanticsLabel: 'Loading'),
          ),
      ],
    );

    final pad = ScreenSize.of(context).pagePadding;
    return Column(
      children: [
        Expanded(
          child: FsLiveRefresh(
            onRefresh: () => ref.invalidate(widget.provider(widget.query)),
            child: list,
          ),
        ),
        if (shown != null && shown.total > 0)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: widget.padding?.left ?? pad,
              vertical: AppSpacing.sm,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.borderLight)),
            ),
            child: FsPager(page: query.page, total: shown.total, onPage: _goTo),
          ),
      ],
    );
  }

  Widget _rows(PagedList<T> page) {
    final sectionOf = widget.sectionOf;
    return ListView.separated(
      // A new page starts at the top; reading the same page again keeps its place.
      key: ValueKey(_shownQuery),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: widget.padding ?? fsListPadding(context, hasFab: widget.hasFab),
      itemCount: page.items.length,
      separatorBuilder: (_, _) => SizedBox(height: widget.gap),
      itemBuilder: (context, i) {
        final item = page.items[i];
        final row = widget.itemBuilder(item);
        if (sectionOf == null) return row;
        final section = sectionOf(item);
        if (i > 0 && sectionOf(page.items[i - 1]) == section) return row;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [FsSectionHeader(section), row],
        );
      },
    );
  }
}

/// For the state of a page that shows one [FsPagedList]: what it shows now, and how to change it.
mixin PagedListState<W extends StatefulWidget> on State<W> {
  /// What the list shows when the page opens.
  PageQuery get initialQuery => const PageQuery();

  late PageQuery query = initialQuery;

  void showQuery(PageQuery next) => setState(() => query = next);
}
