// Golden (screenshot) tests for the key screens, on phone and wide layouts.
//
// Regenerate after an intentional visual change:
//   flutter test --update-goldens test/goldens
// Goldens are rendered on Windows; font rasterisation differs slightly between operating
// systems, so regenerate them on the CI platform before using them as a CI gate there.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/app.dart';
import 'package:field_service_app/core/network/paging.dart';
import 'package:field_service_app/core/theme/theme_controller.dart';
import 'package:field_service_app/core/time/clock.dart';
import 'package:field_service_app/features/admin/application/admin_providers.dart';
import 'package:field_service_app/features/auth/application/auth_notifier.dart';
import 'package:field_service_app/features/auth/data/auth_models.dart';
import 'package:field_service_app/features/customers/application/customers_provider.dart';
import 'package:field_service_app/features/customers/data/customer_models.dart';
import 'package:field_service_app/features/dashboard/application/dashboard_provider.dart';
import 'package:field_service_app/features/dashboard/data/dashboard_repository.dart';
import 'package:field_service_app/features/leads/data/lead_repository.dart';
import 'package:field_service_app/features/notifications/data/notification_repository.dart';
import 'package:field_service_app/features/tracking/data/tracking_repository.dart';
import 'package:field_service_app/features/work_reports/data/work_report_repository.dart';
import 'package:field_service_app/routing/app_router.dart';

/// Loads every font in the app's FontManifest (Inter, Material Icons) so goldens show real
/// glyphs instead of the test font's boxes.
Future<void> _loadAppFonts() async {
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// Not checked in yet: the dashboard shows the check-in card.
const _offDuty = TrackingStatus(
  policyVersion: '2026-01',
  consentGranted: false,
  onDuty: false,
  trackingAllowed: false,
  intervalSeconds: 300,
  nearCustomerIntervalSeconds: 30,
  distanceFilterM: 100,
  maxAccuracyM: 50,
);

const _phone = Size(390, 844);
const _desktop = Size(1366, 860);

UserProfile _user(UserRole role, String name) => UserProfile(
  id: '00000000-0000-0000-0000-00000000000${role.index}',
  name: name,
  email: '${name.split(' ').first.toLowerCase()}@example.com',
  mobile: '9000000000',
  role: role,
  region: 'West (MH)',
  isActive: true,
);

final _admin = _user(UserRole.salesAdministrator, 'Rohan Deshmukh');
final _supervisor = _user(UserRole.salesSupervisor, 'Anita Kulkarni');
final _executive = _user(UserRole.fieldSalesExecutive, 'Vikram Patil');

class _Auth extends AuthNotifier {
  final UserProfile? user;
  _Auth(this.user);

  @override
  Future<UserProfile?> build() async => user;
}

DashboardData _dashboardFor(UserRole role) => switch (role) {
  UserRole.salesAdministrator => const DashboardData(
    role: UserRole.salesAdministrator,
    scopeLabel: 'Organization Overview',
    metrics: [
      DashboardMetric(key: 'total_users', label: 'Total Users', value: '42'),
      DashboardMetric(key: 'total_teams', label: 'Sales Teams', value: '5'),
      DashboardMetric(key: 'total_customers', label: 'Customers', value: '318'),
      DashboardMetric(key: 'active_leads', label: 'Active Leads', value: '57'),
    ],
  ),
  UserRole.salesSupervisor => const DashboardData(
    role: UserRole.salesSupervisor,
    scopeLabel: 'West Region Alpha',
    metrics: [
      DashboardMetric(key: 'team_members', label: 'Team Members', value: '8'),
      DashboardMetric(key: 'team_customers', label: 'Team Customers', value: '64'),
      DashboardMetric(key: 'active_leads', label: 'Active Leads', value: '13'),
      DashboardMetric(key: 'todays_visits', label: "Today's Visits", value: '11'),
    ],
  ),
  UserRole.fieldSalesExecutive => const DashboardData(
    role: UserRole.fieldSalesExecutive,
    scopeLabel: 'West Region Alpha',
    metrics: [
      DashboardMetric(key: 'my_customers', label: 'My Customers', value: '23'),
      DashboardMetric(key: 'my_leads', label: 'My Leads', value: '6'),
      DashboardMetric(key: 'todays_visits', label: "Today's Visits", value: '3'),
      DashboardMetric(key: 'region', label: 'Region', value: 'West'),
    ],
  ),
};

const _customers = [
  CustomerModel(
    id: 'c1',
    companyName: 'Apex Garments Pvt Ltd',
    contactPerson: 'Rajesh Kumar',
    mobile: '9822000011',
    segment: 'garment',
    location: 'MIDC Bhosari',
    city: 'Pune',
    riskCategory: 'low',
    status: 'active',
  ),
  CustomerModel(
    id: 'c2',
    companyName: 'Sai Exports',
    contactPerson: 'Meera Joshi',
    mobile: '9822000012',
    segment: 'exporter',
    location: 'Andheri East',
    city: 'Mumbai',
    riskCategory: 'medium',
    status: 'overdue',
  ),
  CustomerModel(
    id: 'c3',
    companyName: 'Shree Traders',
    contactPerson: 'Amit Shah',
    mobile: '9822000013',
    segment: 'dealer',
    location: 'Ring Road',
    city: 'Surat',
    riskCategory: 'low',
    status: 'active',
  ),
];

const _leads = [
  LeadModel(
    id: 'l1',
    companyName: 'Metro Apparels',
    contactPerson: 'Suresh Rao',
    phone: '9822223333',
    segment: 'garment',
    status: 'new',
    dealValue: 250000,
    score: 78,
    scoreBand: 'hot',
  ),
  LeadModel(
    id: 'l2',
    companyName: 'Urban Threads',
    contactPerson: 'Kavita Menon',
    phone: '9822224444',
    segment: 'd2c',
    status: 'trial_running',
    score: 46,
    scoreBand: 'warm',
  ),
  LeadModel(
    id: 'l3',
    companyName: 'Coastal Fabrics',
    contactPerson: 'Joseph D’Souza',
    phone: '9822225555',
    segment: 'exporter',
    status: 'converted',
  ),
];

Future<void> _pumpScreen(
  WidgetTester tester, {
  required Size size,
  UserProfile? user,
  String? route,
  List<CustomerModel> customers = _customers,
}) async {
  // flutter_test draws elevation shadows as hard outlines by default; show them as users do.
  // Reset in [_expectGolden]: the framework requires debug flags restored inside the test.
  debugDisableShadows = false;
  tester.view.physicalSize = size * 1.5;
  tester.view.devicePixelRatio = 1.5;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(() => _Auth(user)),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 22, 9, 30)),
        themeChoiceProvider.overrideWithValue(false),
        dashboardDataProvider.overrideWith(
          (ref) async => _dashboardFor(user?.role ?? UserRole.fieldSalesExecutive),
        ),
        workReportSummaryProvider.overrideWith(
          (ref, _) async => WorkReportSummary.fromJson(const {}),
        ),
        customersListProvider.overrideWith(
          (ref, _) async => PagedList(customers, customers.length),
        ),
        leadsListProvider.overrideWith((ref, _) async => PagedList(_leads, _leads.length)),
        unreadNotificationCountProvider.overrideWith((ref) async => 2),
        trackingStatusProvider.overrideWith((ref) async => _offDuty),
        adminUsersPageProvider.overrideWith(
          (ref, _) async => PagedList([_admin, _supervisor, _executive], 48),
        ),
        adminPendingUsersProvider.overrideWith((ref, _) async => const PagedList([], 0)),
      ],
      child: const FieldServiceApp(),
    ),
  );
  await tester.pumpAndSettle();
  if (route != null) {
    ProviderScope.containerOf(
      tester.element(find.byType(FieldServiceApp)),
    ).read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
  }
  await _decodeImages(tester);
}

/// Images decode on a real thread, which the fake test clock never waits for.
Future<void> _decodeImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pumpAndSettle();
}

Future<void> _expectGolden(String name) async {
  try {
    await expectLater(find.byType(FieldServiceApp), matchesGoldenFile('goldens/$name.png'));
  } finally {
    debugDisableShadows = true;
  }
}

void main() {
  setUpAll(_loadAppFonts);

  testWidgets('welcome (phone)', (tester) async {
    await _pumpScreen(tester, size: _phone);
    await _expectGolden('phone_welcome');
  });

  testWidgets('sign in (phone)', (tester) async {
    await _pumpScreen(tester, size: _phone, route: AppRoutes.login);
    await _expectGolden('phone_login');
  });

  testWidgets('request access (phone)', (tester) async {
    await _pumpScreen(tester, size: _phone, route: AppRoutes.register);
    await _expectGolden('phone_register');
  });

  testWidgets('executive dashboard (phone)', (tester) async {
    await _pumpScreen(tester, size: _phone, user: _executive);
    await _expectGolden('phone_dashboard_executive');
  });

  testWidgets('supervisor dashboard (phone)', (tester) async {
    await _pumpScreen(tester, size: _phone, user: _supervisor);
    await _expectGolden('phone_dashboard_supervisor');
  });

  testWidgets('administrator dashboard (desktop)', (tester) async {
    await _pumpScreen(tester, size: _desktop, user: _admin);
    await _expectGolden('desktop_dashboard_admin');
  });

  testWidgets('customers (phone)', (tester) async {
    await _pumpScreen(tester, size: _phone, user: _executive, route: '/customers');
    await _expectGolden('phone_customers');
  });

  testWidgets('customers empty state (phone)', (tester) async {
    await _pumpScreen(
      tester,
      size: _phone,
      user: _executive,
      route: '/customers',
      customers: const [],
    );
    await _expectGolden('phone_customers_empty');
  });

  testWidgets('customers (desktop)', (tester) async {
    await _pumpScreen(tester, size: _desktop, user: _supervisor, route: '/customers');
    await _expectGolden('desktop_customers');
  });

  testWidgets('lead pipeline (phone)', (tester) async {
    await _pumpScreen(tester, size: _phone, user: _executive, route: '/leads');
    await _expectGolden('phone_leads');
  });

  testWidgets('user management (desktop)', (tester) async {
    await _pumpScreen(tester, size: _desktop, user: _admin, route: '/users');
    await _expectGolden('desktop_users');
  });

  testWidgets('profile (phone)', (tester) async {
    await _pumpScreen(tester, size: _phone, user: _supervisor, route: '/profile');
    await _expectGolden('phone_profile');
  });
}
