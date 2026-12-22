import 'package:flutter/material.dart';

import '../../features/auth/data/auth_models.dart';

/// One navigation destination. The same list drives the phone bottom bar (``primary``
/// items only), the tablet rail, the desktop sidebar and the drawer, so they never disagree.
class NavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;
  final String section;
  final bool primary;

  const NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
    required this.section,
    this.primary = false,
  });

  /// True for this route and anything below it (`/customers/123` selects Customers).
  bool matches(String path) => path == route || path.startsWith('$route/');
}

const _overview = 'Overview';
const _sales = 'Sales';
const _finance = 'Finance & service';
const _admin = 'Administration';

List<NavItem> navItemsFor(UserRole role) => [
  const NavItem(
    label: 'Dashboard',
    icon: Icons.space_dashboard_outlined,
    selectedIcon: Icons.space_dashboard,
    route: '/dashboard',
    section: _overview,
    primary: true,
  ),
  const NavItem(
    label: 'Customers',
    icon: Icons.storefront_outlined,
    selectedIcon: Icons.storefront,
    route: '/customers',
    section: _sales,
    primary: true,
  ),
  const NavItem(
    label: 'Visits',
    icon: Icons.route_outlined,
    selectedIcon: Icons.route,
    route: '/visits',
    section: _sales,
    primary: true,
  ),
  const NavItem(
    label: 'Lead Pipeline',
    icon: Icons.filter_alt_outlined,
    selectedIcon: Icons.filter_alt,
    route: '/leads',
    section: _sales,
  ),
  const NavItem(
    label: 'Invoices',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
    route: '/invoices',
    section: _finance,
  ),
  const NavItem(
    label: 'Payments',
    icon: Icons.payments_outlined,
    selectedIcon: Icons.payments,
    route: '/payments',
    section: _finance,
  ),
  const NavItem(
    label: 'Expense Claims',
    icon: Icons.request_quote_outlined,
    selectedIcon: Icons.request_quote,
    route: '/expenses',
    section: _finance,
  ),
  const NavItem(
    label: 'Complaints',
    icon: Icons.support_agent_outlined,
    selectedIcon: Icons.support_agent,
    route: '/complaints',
    section: _finance,
  ),
  if (role == UserRole.salesAdministrator) ...const [
    NavItem(
      label: 'Users',
      icon: Icons.manage_accounts_outlined,
      selectedIcon: Icons.manage_accounts,
      route: '/users',
      section: _admin,
    ),
    NavItem(
      label: 'Teams',
      icon: Icons.groups_outlined,
      selectedIcon: Icons.groups,
      route: '/teams',
      section: _admin,
    ),
  ] else
    const NavItem(
      label: 'My Team',
      icon: Icons.groups_outlined,
      selectedIcon: Icons.groups,
      route: '/my-team',
      section: _sales,
    ),
  const NavItem(
    label: 'Profile',
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
    route: '/profile',
    section: _overview,
    primary: true,
  ),
];
