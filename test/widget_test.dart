import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/app.dart';
import 'package:field_service_app/features/auth/application/auth_notifier.dart';
import 'package:field_service_app/features/auth/data/auth_models.dart';
import 'package:field_service_app/features/dashboard/application/dashboard_provider.dart';
import 'package:field_service_app/features/dashboard/data/dashboard_repository.dart';

class _FakeUnauthenticatedNotifier extends AuthNotifier {
  @override
  Future<UserProfile?> build() async => null;
}

class _FakeRoleNotifier extends AuthNotifier {
  final UserProfile profile;
  _FakeRoleNotifier(this.profile);

  @override
  Future<UserProfile?> build() async => profile;
}

void main() {
  testWidgets('Redirects unauthenticated user to FIELD SERVICE LoginScreen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_FakeUnauthenticatedNotifier.new)],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('FIELD SERVICE'), findsOneWidget);
    expect(find.text('SIGN IN'), findsOneWidget);
  });

  testWidgets('Routes Sales Administrator to Admin dashboard with live metrics', (tester) async {
    const admin = UserProfile(
      id: '11111111-1111-1111-1111-111111111111',
      name: 'Admin User',
      email: 'admin@example.com',
      mobile: '9000000001',
      role: UserRole.salesAdministrator,
      isActive: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _FakeRoleNotifier(admin)),
          dashboardDataProvider.overrideWith(
            (ref) async => const DashboardData(
              role: UserRole.salesAdministrator,
              scopeLabel: 'Organization Overview',
              metrics: [
                DashboardMetric(key: 'total_users', label: 'Total Users', value: '12'),
                DashboardMetric(key: 'total_teams', label: 'Sales Teams', value: '3'),
              ],
            ),
          ),
        ],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining(RegExp(r'^Good (morning|afternoon|evening), Admin$')),
      findsOneWidget,
    );
    // 800 px wide is the tablet layout: navigation lives in the rail, not a bottom bar.
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Organization Overview'), findsOneWidget);
    expect(find.text('User & Role Management'), findsOneWidget);
    expect(find.byIcon(Icons.manage_accounts), findsOneWidget);
  });

  testWidgets('Routes Sales Supervisor to My Sales Team workspace', (tester) async {
    const supervisor = UserProfile(
      id: '22222222-2222-2222-2222-222222222222',
      name: 'Supervisor User',
      email: 'sup@example.com',
      mobile: '9000000002',
      role: UserRole.salesSupervisor,
      isActive: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _FakeRoleNotifier(supervisor)),
          dashboardDataProvider.overrideWith(
            (ref) async => const DashboardData(
              role: UserRole.salesSupervisor,
              scopeLabel: 'Alpha Team',
              metrics: [DashboardMetric(key: 'team_members', label: 'Team Members', value: '5')],
            ),
          ),
        ],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining(RegExp(r'^Good (morning|afternoon|evening), Supervisor$')),
      findsOneWidget,
    );
    expect(find.text('Alpha Team'), findsOneWidget);
    expect(find.text('My Sales Team'), findsOneWidget);
  });
}
