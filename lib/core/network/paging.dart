import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/misc.dart';

import 'api_client.dart';
import 'json.dart';

/// Records on one page of every list in the app.
const kPageSize = 15;

/// Pages needed for [total] records (at least one).
int pageCountFor(int total) => total <= 0 ? 1 : (total + kPageSize - 1) ~/ kPageSize;

/// One page of a list, and how many records match on the server.
class PagedList<T> {
  final List<T> items;
  final int total;

  const PagedList(this.items, this.total);
}

/// What a list shows: its page, search text and filters. The server applies all three, so the
/// page numbers and the total always belong to the filtered list. Changing the search or a
/// filter goes back to page 1.
@immutable
class PageQuery {
  final int page;
  final String search;

  /// API parameter names and values. A filter that is off is not in the map.
  final Map<String, String> filters;

  const PageQuery({this.page = 1, this.search = '', this.filters = const {}});

  PageQuery toPage(int page) => PageQuery(page: page, search: search, filters: filters);

  PageQuery withSearch(String search) => PageQuery(search: search.trim(), filters: filters);

  /// Sets the given filters; null switches one off. The others stay as they are.
  PageQuery withFilters(Map<String, String?> changes) {
    final next = {...filters};
    changes.forEach((key, value) => value == null ? next.remove(key) : next[key] = value);
    return PageQuery(search: search, filters: next);
  }

  Map<String, dynamic> get params => {
    ...filters,
    if (search.isNotEmpty) 'search': search,
    'page': page,
    'page_size': kPageSize,
  };

  @override
  bool operator ==(Object other) =>
      other is PageQuery &&
      other.page == page &&
      other.search == search &&
      mapEquals(other.filters, filters);

  @override
  int get hashCode => Object.hash(
    page,
    search,
    Object.hashAllUnordered(filters.entries.map((e) => Object.hash(e.key, e.value))),
  );
}

/// A provider that reads one page per [PageQuery]. Invalidate it (without an argument) after a
/// change: the page on screen is read again and stays where it is.
typedef PageProvider<T> = FutureProviderFamily<PagedList<T>, PageQuery>;

/// Reads one page of a paginated endpoint. [fixed] parameters are not the user's to change.
Future<PagedList<T>> fetchPage<T>(
  ApiClient api,
  String path,
  T Function(Map<String, dynamic>) fromJson,
  PageQuery query, {
  Map<String, dynamic> fixed = const {},
}) => _read(api, path, fromJson, {...query.params, ...fixed});

/// Reads every page. Only for dropdowns that need all options; lists use [fetchPage].
Future<List<T>> fetchAllPages<T>(
  ApiClient api,
  String path,
  T Function(Map<String, dynamic>) fromJson, {
  Map<String, dynamic> query = const {},
}) async {
  const pageSize = 100, maxPages = 50;
  final all = <T>[];
  for (var page = 1; page <= maxPages; page++) {
    final next = await _read(api, path, fromJson, {...query, 'page': page, 'page_size': pageSize});
    all.addAll(next.items);
    if (next.items.isEmpty || all.length >= next.total) break;
  }
  return all;
}

Future<PagedList<T>> _read<T>(
  ApiClient api,
  String path,
  T Function(Map<String, dynamic>) fromJson,
  Map<String, dynamic> params,
) async {
  final res = await api.get(path, queryParameters: params);
  final items = asMapList(res['data']).map(fromJson).toList();
  return PagedList(items, asInt(asMap(res['meta'])['total'], items.length));
}
