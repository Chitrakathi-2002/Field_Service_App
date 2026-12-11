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
  testWidgets('Public HomeScreen opens first without forced login', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_FakeUnauthenticatedNotifier.new)],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Field Service'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Create New Account'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
  });

  testWidgets('RegistrationScreen only exposes Supervisor and Executive roles', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_FakeUnauthenticatedNotifier.new)],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    final createBtn = find.text('CREATE NEW ACCOUNT');
    await tester.ensureVisible(createBtn);
    await tester.tap(createBtn);
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Sales Administrator'), findsNothing);
  });

  testWidgets('Routes Sales Administrator to AdminDashboardScreen', (tester) async {
    const admin = UserProfile(
      id: '11111111-1111-1111-1111-111111111111',
      fullName: 'Admin User',
      email: 'admin@example.com',
      mobileNumber: '9000000001',
      role: UserRole.salesAdministrator,
      accountStatus: 'ACTIVE',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _FakeRoleNotifier(admin)),
          adminDashboardProvider.overrideWith(
            (ref) async => const AdminDashboardData(
              totalSupervisors: 2,
              totalExecutives: 5,
              totalCustomers: 14,
              assignedExecutives: 3,
              unassignedExecutives: 2,
            ),
          ),
        ],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Administrator Dashboard'), findsOneWidget);
    expect(find.text('Welcome, Admin User'), findsOneWidget);
    expect(find.text('Total Sales Supervisors'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
  });

  testWidgets('Routes Sales Supervisor to SupervisorDashboardScreen', (tester) async {
    const supervisor = UserProfile(
      id: '22222222-2222-2222-2222-222222222222',
      fullName: 'Supervisor User',
      email: 'sup@example.com',
      mobileNumber: '9000000002',
      role: UserRole.salesSupervisor,
      accountStatus: 'ACTIVE',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _FakeRoleNotifier(supervisor)),
          supervisorDashboardProvider.overrideWith(
            (ref) async => const SupervisorDashboardData(
              totalAssignedExecutives: 3,
              totalTeamCustomers: 9,
              activeTeamMembers: 3,
              inactiveOrPendingTeamMembers: 0,
            ),
          ),
        ],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Supervisor Dashboard'), findsOneWidget);
    expect(find.text('Welcome, Supervisor User'), findsOneWidget);
    expect(find.text('Assigned Executives'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
  });

  testWidgets('Routes Field Sales Executive to ExecutiveDashboardScreen', (tester) async {
    const executive = UserProfile(
      id: '33333333-3333-3333-3333-333333333333',
      fullName: 'Executive User',
      email: 'exec@example.com',
      mobileNumber: '9000000003',
      role: UserRole.fieldSalesExecutive,
      accountStatus: 'ACTIVE',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _FakeRoleNotifier(executive)),
          executiveDashboardProvider.overrideWith(
            (ref) async => const ExecutiveDashboardData(
              myTotalCustomers: 4,
              assignedSupervisor: null,
              accountInfo: executive,
            ),
          ),
        ],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Executive Dashboard'), findsOneWidget);
    expect(find.text('My Total Customers'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });
}
