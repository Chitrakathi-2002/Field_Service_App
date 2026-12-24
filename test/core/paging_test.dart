import 'package:field_service_app/core/formatting/dates.dart';
import 'package:field_service_app/core/network/api_client.dart';
import 'package:field_service_app/core/network/paging.dart';
import 'package:field_service_app/core/theme/app_theme.dart';
import 'package:field_service_app/core/widgets/fs_live_refresh.dart';
import 'package:field_service_app/core/widgets/fs_page_parts.dart';
import 'package:field_service_app/core/widgets/fs_paged_list.dart';
import 'package:field_service_app/core/widgets/fs_pager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Serves numbered records in pages, like the API. `search` keeps numbers containing the text,
/// `parity` keeps odd or even ones.
class _FakeApi implements ApiClient {
  int total;
  bool offline = false;
  final requests = <Map<String, dynamic>>[];

  _FakeApi(this.total);

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    final q = queryParameters!;
    requests.add(q);
    if (offline) throw Exception('No connection');
    final page = q['page'] as int, size = q['page_size'] as int;
    final matches = [
      for (var i = 1; i <= total; i++)
        if ('$i'.contains(q['search'] as String? ?? '') &&
            (q['parity'] == null || (q['parity'] == 'odd') == i.isOdd))
          i,
    ];
    return {
      'data': [
        for (final n in matches.skip((page - 1) * size).take(size)) <String, dynamic>{'n': n},
      ],
      'meta': <String, dynamic>{'total': matches.length},
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

int _number(Map<String, dynamic> json) => json['n'] as int;

final _apiProvider = Provider<ApiClient>((ref) => throw UnimplementedError());

final _numbers = FutureProvider.autoDispose.family<PagedList<int>, PageQuery>(
  (ref, query) => fetchPage(ref.read(_apiProvider), '/n', _number, query),
);

class _NumbersScreen extends ConsumerStatefulWidget {
  const _NumbersScreen();

  @override
  ConsumerState<_NumbersScreen> createState() => _NumbersScreenState();
}

class _NumbersScreenState extends ConsumerState<_NumbersScreen> {
  PageQuery _query = const PageQuery();

  void _show(PageQuery query) => setState(() => _query = query);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        FsListToolbar(
          search: FsSearchField(
            hint: 'Search',
            value: _query.search,
            onChanged: (text) => _show(_query.withSearch(text)),
          ),
          filters: FsFilterChips<String?>(
            options: const [(null, 'All'), ('odd', 'Odd'), ('even', 'Even')],
            selected: _query.filters['parity'],
            onSelected: (parity) => _show(_query.withFilters({'parity': parity})),
          ),
        ),
        Expanded(
          child: FsPagedList<int>(
            provider: _numbers,
            query: _query,
            onQuery: _show,
            what: 'numbers',
            empty: const Text('Nothing here'),
            itemBuilder: (n) => SizedBox(height: 20, child: Text('Row $n')),
          ),
        ),
      ],
    ),
  );
}

Future<_FakeApi> _pumpNumbers(WidgetTester tester, {required int total, double width = 390}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = _FakeApi(total);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [_apiProvider.overrideWithValue(api)],
      child: MaterialApp(theme: AppTheme.lightTheme, home: const _NumbersScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

List<int> _rows(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(find.textContaining('Row ')))
    int.parse(text.data!.substring(4)),
];

Finder _page(int n) => find.descendant(of: find.byType(FsPager), matching: find.text('$n'));

void main() {
  test('fetchAllPages reads past the first page', () async {
    final all = await fetchAllPages(_FakeApi(250), '/n', _number);
    expect(all, List.generate(250, (i) => i + 1));
    expect(await fetchAllPages(_FakeApi(0), '/n', _number), isEmpty);
  });

  test('a new search or filter starts at page 1; a page change keeps both', () {
    const start = PageQuery(page: 4, filters: {'status': 'open'});
    expect(start.withSearch(' ravi ').page, 1);
    expect(start.withSearch(' ravi ').params, {
      'status': 'open',
      'search': 'ravi',
      'page': 1,
      'page_size': 15,
    });
    expect(start.withFilters({'status': null, 'band': 'hot'}).filters, {'band': 'hot'});
    expect(start.withFilters({'band': 'hot'}).page, 1);
    expect(start.withSearch('ravi').toPage(3).params, containsPair('search', 'ravi'));
    // Equal queries must share one request, whatever order the filters were chosen in.
    const a = PageQuery(filters: {'x': '1', 'y': '2'}),
        b = PageQuery(filters: {'y': '2', 'x': '1'});
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a == a.toPage(2), isFalse);
  });

  test('page numbers keep the ends and the current page in reach', () {
    expect(pageNumbers(1, 3), [1, 2, 3]);
    expect(pageNumbers(1, 29), [1, 2, 3, 4, 5, null, 29]);
    expect(pageNumbers(5, 29), [1, null, 4, 5, 6, null, 29]);
    expect(pageNumbers(26, 29), [1, null, 25, 26, 27, 28, 29]);
    for (var count = 1; count <= 40; count++) {
      for (var page = 1; page <= count; page++) {
        final numbers = pageNumbers(page, count);
        expect(numbers, containsAll({1, page, count}));
        expect(numbers.length, count < 7 ? count : 7);
        final shown = numbers.nonNulls.toList();
        expect(shown, [...shown.toSet()]..sort());
      }
    }
    expect([0, 1, 15, 16, 30, 31].map(pageCountFor), [1, 1, 1, 2, 2, 3]);
  });

  testWidgets('shows 15 rows a page and moves by number and arrow', (tester) async {
    final api = await _pumpNumbers(tester, total: 100);
    expect(_rows(tester), List.generate(15, (i) => i + 1));
    expect(find.text('Showing 1–15 of 100'), findsOneWidget);

    await tester.tap(_page(3));
    await tester.pumpAndSettle();
    expect(_rows(tester), List.generate(15, (i) => i + 31));

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(_rows(tester).first, 46);

    await tester.tap(_page(7));
    await tester.pumpAndSettle();
    expect(_rows(tester), List.generate(10, (i) => i + 91));
    expect(find.text('Showing 91–100 of 100'), findsOneWidget);

    // Nothing after the last page.
    final sent = api.requests.length;
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(api.requests, hasLength(sent));
    expect(api.requests.every((r) => r['page_size'] == 15), isTrue);
  });

  testWidgets('filter and search restart at page 1 and stay on while paging', (tester) async {
    final api = await _pumpNumbers(tester, total: 100);
    await tester.tap(_page(5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Odd'));
    await tester.pumpAndSettle();
    expect(find.text('Showing 1–15 of 50'), findsOneWidget);
    expect(_rows(tester), List.generate(15, (i) => 2 * i + 1));

    await tester.tap(_page(4));
    await tester.pumpAndSettle();
    expect(_rows(tester), [91, 93, 95, 97, 99]);

    final sent = api.requests.length;
    await tester.enterText(find.byType(TextField), '1');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), '10');
    await tester.enterText(find.byType(TextField), '1');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(api.requests, hasLength(sent + 1), reason: 'one request once typing pauses');
    expect(api.requests.last, {'parity': 'odd', 'search': '1', 'page': 1, 'page_size': 15});
    // 1, 11…19 and 21…91: fourteen odd numbers with a 1, all on one page.
    expect(find.text('Showing 1–14 of 14'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  testWidgets('no match offers to clear the filters', (tester) async {
    await _pumpNumbers(tester, total: 100);
    await tester.enterText(find.byType(TextField), 'zebra');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('No matching numbers'), findsOneWidget);
    expect(find.text('Nothing here'), findsNothing);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Showing 1–15 of 100'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
  });

  testWidgets('an empty list shows its own message and no pager', (tester) async {
    await _pumpNumbers(tester, total: 0);
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.textContaining('Showing'), findsNothing);
  });

  testWidgets('a change reloads the same page, and steps back when it is gone', (tester) async {
    final api = await _pumpNumbers(tester, total: 32);
    await tester.tap(_page(3));
    await tester.pumpAndSettle();
    expect(_rows(tester), [31, 32]);

    final ref = ProviderScope.containerOf(tester.element(find.byType(_NumbersScreen)));
    api.total = 31;
    ref.invalidate(_numbers);
    await tester.pumpAndSettle();
    expect(_rows(tester), [31]);

    api.total = 30;
    ref.invalidate(_numbers);
    await tester.pumpAndSettle();
    expect(_rows(tester), List.generate(15, (i) => i + 16));
    expect(find.text('Showing 16–30 of 30'), findsOneWidget);
  });

  testWidgets("other people's changes appear within a minute, on the same page", (tester) async {
    final api = await _pumpNumbers(tester, total: 32);
    await tester.tap(_page(3));
    await tester.pumpAndSettle();
    expect(_rows(tester), [31, 32]);

    api.total = 34;
    await tester.pump(FsLiveRefresh.every);
    await tester.pumpAndSettle();
    expect(_rows(tester), [31, 32, 33, 34]);

    // Without a connection the rows stay, and the next refresh catches up.
    api
      ..total = 33
      ..offline = true;
    await tester.pump(FsLiveRefresh.every);
    await tester.pumpAndSettle();
    expect(_rows(tester), [31, 32, 33, 34]);
    api.offline = false;
    await tester.pump(FsLiveRefresh.every);
    await tester.pumpAndSettle();
    expect(_rows(tester), [31, 32, 33]);
  });

  testWidgets('a hidden app does not ask; coming back asks at once', (tester) async {
    final api = await _pumpNumbers(tester, total: 5);
    void move(List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    move([AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);
    final sent = api.requests.length;
    await tester.pump(FsLiveRefresh.every * 3);
    expect(api.requests, hasLength(sent));

    api.total = 6;
    move([AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pumpAndSettle();
    expect(_rows(tester).last, 6);
  });

  testWidgets('the pager fits the narrowest phones with three-digit pages', (tester) async {
    await _pumpNumbers(tester, total: 9000, width: 320);
    await tester.tap(_page(600));
    await tester.pumpAndSettle();
    expect(_rows(tester).last, 9000);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a list held on the device uses the same pager', (tester) async {
    var items = List.generate(20, (i) => i);
    late StateSetter change;
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: StatefulBuilder(
            builder: (_, setState) {
              change = setState;
              return SingleChildScrollView(
                child: FsLocalPages<int>(
                  items: items,
                  builder: (_, shown) => Column(children: [for (final n in shown) Text('Row $n')]),
                ),
              );
            },
          ),
        ),
      ),
    );
    expect(_rows(tester), List.generate(15, (i) => i));
    await tester.tap(_page(2));
    await tester.pumpAndSettle();
    expect(_rows(tester), [15, 16, 17, 18, 19]);
    change(() => items = items.take(4).toList());
    await tester.pumpAndSettle();
    expect(_rows(tester), [0, 1, 2, 3]);
    expect(find.byType(FsPager), findsNothing);
  });

  test('dates, times and durations are written for people', () {
    expect(formatApiDay('2026-12-04'), '4 Dec 2026');
    expect(formatApiDay('soon'), 'soon');
    expect(formatApiTime('13:20:00'), '1:20 PM');
    expect(formatApiTime('09:40'), '9:40 AM');
    expect(formatApiTime(''), '');
    expect(formatMinutes(45), '45 min');
    expect(formatMinutes(120), '2 h');
    expect(formatMinutes(711), '11 h 51 min');
  });
}
