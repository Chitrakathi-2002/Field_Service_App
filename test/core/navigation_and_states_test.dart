import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/core/errors/api_exception.dart';
import 'package:field_service_app/core/navigation/nav_items.dart';
import 'package:field_service_app/core/theme/app_theme.dart';
import 'package:field_service_app/core/widgets/fs_badges.dart';
import 'package:field_service_app/core/widgets/fs_state_views.dart';
import 'package:field_service_app/features/auth/data/auth_models.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: Scaffold(body: child),
);

void main() {
  group('role navigation', () {
    List<String> primaryRoutes(UserRole role) =>
        navItemsFor(role).where((i) => i.primary).map((i) => i.route).toList();

    test('every role gets at most five bottom-bar destinations, home first, profile last', () {
      for (final role in UserRole.values) {
        final routes = primaryRoutes(role);
        expect(routes.length, inInclusiveRange(3, 5), reason: '$role');
        expect(routes.first, '/dashboard', reason: '$role');
        expect(routes.last, '/profile', reason: '$role');
      }
    });

    test('executive bar is built around field work', () {
      expect(primaryRoutes(UserRole.fieldSalesExecutive), [
        '/dashboard',
        '/customers',
        '/leads',
        '/visits',
        '/profile',
      ]);
    });

    test('supervisor bar puts the team first', () {
      expect(primaryRoutes(UserRole.salesSupervisor), [
        '/dashboard',
        '/my-team',
        '/leads',
        '/visits',
        '/profile',
      ]);
    });

    test('administrator bar puts people and teams first', () {
      expect(primaryRoutes(UserRole.salesAdministrator), [
        '/dashboard',
        '/users',
        '/teams',
        '/leads',
        '/profile',
      ]);
    });

    test('admin-only destinations never appear for other roles', () {
      for (final role in [UserRole.salesSupervisor, UserRole.fieldSalesExecutive]) {
        final routes = navItemsFor(role).map((i) => i.route);
        expect(routes, isNot(contains('/users')), reason: '$role');
        expect(routes, isNot(contains('/teams')), reason: '$role');
      }
    });

    test('no destination is listed twice', () {
      for (final role in UserRole.values) {
        final routes = navItemsFor(role).map((i) => i.route).toList();
        expect(routes.toSet().length, routes.length, reason: '$role');
      }
    });
  });

  group('state views', () {
    testWidgets('error state shows the API message and retries', (tester) async {
      var retries = 0;
      await tester.pumpWidget(
        _host(
          FsAsyncView<List<int>>(
            value: const AsyncValue.error(
              ApiException(message: 'Server is busy', statusCode: 503),
              StackTrace.empty,
            ),
            what: 'customers',
            onRetry: () => retries++,
            data: (_) => const SizedBox(),
          ),
        ),
      );
      expect(find.text("Couldn't load customers"), findsOneWidget);
      expect(find.text('Server is busy'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      expect(retries, 1);
    });

    testWidgets('unknown errors never leak internals', (tester) async {
      await tester.pumpWidget(
        _host(
          FsAsyncView<int>(
            value: AsyncValue.error(StateError('socket closed at 0xdeadbeef'), StackTrace.empty),
            what: 'leads',
            data: (_) => const SizedBox(),
          ),
        ),
      );
      expect(find.textContaining('0xdeadbeef'), findsNothing);
      expect(find.text('Something went wrong. Please try again.'), findsOneWidget);
    });

    testWidgets('empty data shows the empty state, not a blank list', (tester) async {
      await tester.pumpWidget(
        _host(
          FsAsyncView<List<int>>(
            value: const AsyncValue.data([]),
            what: 'visits',
            isEmpty: (v) => v.isEmpty,
            empty: const FsEmptyState(icon: Icons.route, title: 'No visits logged yet'),
            data: (_) => const Text('list'),
          ),
        ),
      );
      expect(find.text('No visits logged yet'), findsOneWidget);
      expect(find.text('list'), findsNothing);
    });

    testWidgets('loading shows skeleton rows without an endless animation', (tester) async {
      await tester.pumpWidget(
        _host(
          FsAsyncView<int>(
            value: const AsyncValue.loading(),
            what: 'teams',
            data: (_) => const SizedBox(),
          ),
        ),
      );
      expect(find.byType(FsSkeletonList), findsOneWidget);
      // Static skeletons settle immediately; a shimmer would time out here.
      await tester.pumpAndSettle();
    });

    test('status labels are humanised', () {
      expect(FsStatusBadge.humanize('trial_running'), 'Trial running');
      expect(FsStatusBadge.humanize('NEW'), 'New');
      expect(FsStatusBadge.humanize(''), '');
    });
  });
}
