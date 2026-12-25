import 'package:flutter/material.dart';

import '../../features/auth/data/auth_models.dart';
import '../../routing/app_routes.dart';

/// One navigation destination. The same list drives the phone bottom bar ([primary] items
/// only), the tablet rail, the desktop sidebar and the drawer, so they never disagree.
class NavItem {
  final String label;

  /// Label in the phone bottom bar, where space is tight.
  final String shortLabel;
  final IconData icon;
  final IconData selectedIcon;
  final String route;
  final String section;
  final bool primary;

  const NavItem({
    required this.label,
    String? shortLabel,
    required this.icon,
    required this.selectedIcon,
    required this.route,
    required this.section,
    this.primary = false,
  }) : shortLabel = shortLabel ?? label;

  /// True for this route and anything below it (`/customers/123` selects Customers).
  bool matches(String path) => path == route || path.startsWith('$route/');

  NavItem asPrimary() => NavItem(
    label: label,
    shortLabel: shortLabel,
    icon: icon,
    selectedIcon: selectedIcon,
    route: route,
    section: section,
    primary: true,
  );

  NavItem inSection(String newSection) => NavItem(
    label: label,
    shortLabel: shortLabel,
    icon: icon,
    selectedIcon: selectedIcon,
    route: route,
    section: newSection,
    primary: primary,
  );
}

// Sections, in display order.
const _overview = 'Overview';
const _admin = 'Administration';
const _team = 'My team';
const _sales = 'Sales';
const _finance = 'Finance & service';
const _insights = 'Insights';

// ---------------------------------------------------------------- destinations

const _home = NavItem(
  label: 'Dashboard',
  shortLabel: 'Home',
  icon: Icons.space_dashboard_outlined,
  selectedIcon: Icons.space_dashboard,
  route: AppRoutes.dashboard,
  section: _overview,
  primary: true,
);
const _profile = NavItem(
  label: 'Profile',
  icon: Icons.person_outline,
  selectedIcon: Icons.person,
  route: AppRoutes.profile,
  section: _overview,
  primary: true,
);
const _customers = NavItem(
  label: 'Customers',
  icon: Icons.storefront_outlined,
  selectedIcon: Icons.storefront,
  route: AppRoutes.customers,
  section: _sales,
);
const _leads = NavItem(
  label: 'Lead Pipeline',
  shortLabel: 'Leads',
  icon: Icons.filter_alt_outlined,
  selectedIcon: Icons.filter_alt,
  route: AppRoutes.leads,
  section: _sales,
);
const _visits = NavItem(
  label: 'Visits',
  icon: Icons.route_outlined,
  selectedIcon: Icons.route,
  route: AppRoutes.visits,
  section: _sales,
);
const _myTeam = NavItem(
  label: 'My Team',
  shortLabel: 'Team',
  icon: Icons.groups_outlined,
  selectedIcon: Icons.groups,
  route: AppRoutes.myTeam,
  section: _sales,
);
const _users = NavItem(
  label: 'Users',
  icon: Icons.manage_accounts_outlined,
  selectedIcon: Icons.manage_accounts,
  route: AppRoutes.users,
  section: _admin,
);
const _teams = NavItem(
  label: 'Teams',
  icon: Icons.groups_outlined,
  selectedIcon: Icons.groups,
  route: AppRoutes.teams,
  section: _admin,
);
const _invoices = NavItem(
  label: 'Invoices',
  icon: Icons.receipt_long_outlined,
  selectedIcon: Icons.receipt_long,
  route: AppRoutes.invoices,
  section: _finance,
);
const _payments = NavItem(
  label: 'Payments',
  icon: Icons.payments_outlined,
  selectedIcon: Icons.payments,
  route: AppRoutes.payments,
  section: _finance,
);
const _expenses = NavItem(
  label: 'Expense Claims',
  shortLabel: 'Expenses',
  icon: Icons.request_quote_outlined,
  selectedIcon: Icons.request_quote,
  route: AppRoutes.expenses,
  section: _finance,
);
const _complaints = NavItem(
  label: 'Complaints',
  icon: Icons.support_agent_outlined,
  selectedIcon: Icons.support_agent,
  route: AppRoutes.complaints,
  section: _finance,
);

const _analytics = NavItem(
  label: 'Analytics',
  icon: Icons.insights_outlined,
  selectedIcon: Icons.insights,
  route: AppRoutes.analytics,
  section: _insights,
);
const _myPerformance = NavItem(
  label: 'My Performance',
  shortLabel: 'Performance',
  icon: Icons.insights_outlined,
  selectedIcon: Icons.insights,
  route: AppRoutes.analytics,
  section: _insights,
);
const _reports = NavItem(
  label: 'Reports',
  icon: Icons.summarize_outlined,
  selectedIcon: Icons.summarize,
  route: AppRoutes.reports,
  section: _insights,
);
const _myReports = NavItem(
  label: 'My Reports',
  shortLabel: 'Reports',
  icon: Icons.summarize_outlined,
  selectedIcon: Icons.summarize,
  route: AppRoutes.reports,
  section: _insights,
);
const _workReports = NavItem(
  label: 'Work Reports',
  icon: Icons.assignment_ind_outlined,
  selectedIcon: Icons.assignment_ind,
  route: AppRoutes.workReports,
  section: _insights,
);
const _myWorkReport = NavItem(
  label: 'My Work Report',
  shortLabel: 'My Work',
  icon: Icons.assignment_ind_outlined,
  selectedIcon: Icons.assignment_ind,
  route: AppRoutes.workReports,
  section: _insights,
);
const _targets = NavItem(
  label: 'Targets',
  icon: Icons.flag_outlined,
  selectedIcon: Icons.flag,
  route: AppRoutes.targets,
  section: _insights,
);
const _alerts = NavItem(
  label: 'Performance Alerts',
  shortLabel: 'Alerts',
  icon: Icons.notification_important_outlined,
  selectedIcon: Icons.notification_important,
  route: AppRoutes.alerts,
  section: _insights,
);
const _liveMap = NavItem(
  label: 'Live Map',
  icon: Icons.map_outlined,
  selectedIcon: Icons.map,
  route: AppRoutes.liveMap,
  section: _insights,
);
const _locationHistory = NavItem(
  label: 'Location History',
  shortLabel: 'Routes',
  icon: Icons.timeline_outlined,
  selectedIcon: Icons.timeline,
  route: AppRoutes.locationHistory,
  section: _insights,
);
const _myRoute = NavItem(
  label: 'My Route',
  icon: Icons.timeline_outlined,
  selectedIcon: Icons.timeline,
  route: AppRoutes.locationHistory,
  section: _insights,
);
const _duplicates = NavItem(
  label: 'Duplicate Customers',
  shortLabel: 'Duplicates',
  icon: Icons.merge_type_outlined,
  selectedIcon: Icons.merge_type,
  route: AppRoutes.duplicates,
  section: _admin,
);
const _audit = NavItem(
  label: 'Audit Trail',
  shortLabel: 'Audit',
  icon: Icons.history_outlined,
  selectedIcon: Icons.history,
  route: AppRoutes.audit,
  section: _admin,
);
const _systemSettings = NavItem(
  label: 'System Settings',
  shortLabel: 'Settings',
  icon: Icons.tune_outlined,
  selectedIcon: Icons.tune,
  route: AppRoutes.settings,
  section: _admin,
);

/// Navigation per role. Each role's phone bottom bar holds the five places that role uses
/// most; everything else is one tap away in the drawer (phone) or always visible in the
/// rail/sidebar (tablet, desktop). The server enforces access; this only decides layout.
///
/// * Executive: daily field work first: customers, leads, visits.
/// * Supervisor: the team first, then its pipeline and visits.
/// * Administrator: people and teams first, then the company-wide pipeline.
List<NavItem> navItemsFor(UserRole role) => switch (role) {
  UserRole.fieldSalesExecutive => [
    _home,
    _customers.asPrimary(),
    _leads.asPrimary(),
    _visits.asPrimary(),
    _myTeam,
    _invoices,
    _payments,
    _expenses,
    _complaints,
    _myPerformance,
    _myWorkReport,
    _myReports,
    _targets,
    _alerts,
    _myRoute,
    _profile,
  ],
  UserRole.salesSupervisor => [
    _home,
    _myTeam.inSection(_team).asPrimary(),
    _leads.inSection(_team).asPrimary(),
    _visits.inSection(_team).asPrimary(),
    _customers.inSection(_team),
    _expenses,
    _invoices,
    _payments,
    _complaints,
    _analytics,
    _workReports,
    _reports,
    _targets,
    _alerts,
    _liveMap,
    _locationHistory,
    _profile,
  ],
  UserRole.salesAdministrator => [
    _home,
    _users.asPrimary(),
    _teams.asPrimary(),
    _duplicates,
    _audit,
    _systemSettings,
    _leads.asPrimary(),
    _customers,
    _visits,
    _invoices,
    _payments,
    _expenses,
    _complaints,
    _analytics,
    _workReports,
    _reports,
    _targets,
    _alerts,
    _liveMap,
    _locationHistory,
    _profile,
  ],
};
