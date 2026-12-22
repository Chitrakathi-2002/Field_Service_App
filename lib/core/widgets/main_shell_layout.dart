import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_notifier.dart';
import '../../features/auth/data/auth_models.dart';
import '../config/app_config.dart';
import '../layout/breakpoints.dart';
import '../navigation/nav_items.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'fs_avatar.dart';

/// Signed-in page frame. Navigation adapts to the window:
///
/// * phone (compact): app bar + drawer + bottom navigation bar
/// * tablet (medium): slim icon rail on the left, no bottom bar
/// * desktop (expanded): full sidebar with sections and the user card, no bottom bar
///
/// The body is centred and capped at [maxContentWidth] so cards and lists keep a sensible
/// size on wide monitors instead of stretching edge to edge.
class MainShellLayout extends ConsumerWidget {
  final Widget body;
  final String title;

  /// Kept for compatibility; the selected item is derived from the current route.
  final int currentNavIndex;
  final Widget? floatingActionButton;
  final double maxContentWidth;
  final List<Widget>? actions;

  const MainShellLayout({
    super.key,
    required this.body,
    this.title = AppConfig.appName,
    this.currentNavIndex = 0,
    this.floatingActionButton,
    this.maxContentWidth = ContentWidth.list,
    this.actions,
  });

  static const _fallbackRoutes = ['/dashboard', '/customers', '/visits', '/profile'];

  String _currentPath(BuildContext context) {
    try {
      return GoRouterState.of(context).uri.path;
    } catch (_) {
      return _fallbackRoutes[currentNavIndex.clamp(0, _fallbackRoutes.length - 1)];
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final role = user?.role ?? UserRole.fieldSalesExecutive;
    final items = navItemsFor(role);
    final path = _currentPath(context);
    final size = ScreenSize.of(context);

    final content = MaxWidth(maxWidth: maxContentWidth, child: body);

    if (size.isCompact) {
      final primary = items.where((i) => i.primary).toList();
      final selected = primary.indexWhere((i) => i.matches(path));
      return Scaffold(
        appBar: _CompactAppBar(title: title, user: user, actions: actions),
        drawer: _NavDrawer(items: items, path: path, user: user),
        body: content,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: NavigationBar(
          height: 64,
          // No item highlighted when the page is not one of the four primary destinations.
          selectedIndex: selected < 0 ? 0 : selected,
          indicatorColor: selected < 0 ? Colors.transparent : null,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (i) => context.go(primary[i].route),
          destinations: [
            for (final item in primary)
              NavigationDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(selected < 0 ? item.icon : item.selectedIcon),
                label: item.label == 'Dashboard' ? 'Home' : item.label,
              ),
          ],
        ),
      );
    }

    return Scaffold(
      floatingActionButton: floatingActionButton,
      body: Row(
        children: [
          if (size.isExpanded)
            _Sidebar(items: items, path: path, user: user)
          else
            _Rail(items: items, path: path, user: user),
          Expanded(
            child: Column(
              children: [
                _WideTopBar(title: title, user: user, actions: actions),
                Expanded(child: content),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- shared pieces

class _LogoMark extends StatelessWidget {
  final double size;

  const _LogoMark({this.size = 26});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Image.asset(
        'assets/images/logo.png',
        height: size,
        width: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            Icon(Icons.location_on_rounded, size: size * 0.8, color: AppColors.accent),
      ),
    );
  }
}

Future<void> _signOut(WidgetRef ref) => ref.read(authProvider.notifier).logout();

class _UserMenuButton extends ConsumerWidget {
  final UserProfile user;

  const _UserMenuButton({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: 'Account',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (value) {
        if (value == 'profile') context.go('/profile');
        if (value == 'logout') _signOut(ref);
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name, style: AppTextStyles.titleSmall),
              Text(user.email, style: AppTextStyles.bodySecondary),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'profile',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.person_outline),
            title: Text('My profile'),
          ),
        ),
        const PopupMenuItem(
          value: 'logout',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.logout, color: AppColors.error),
            title: Text('Sign out', style: TextStyle(color: AppColors.error)),
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: FsAvatar(name: user.name, radius: 17),
      ),
    );
  }
}

// ---------------------------------------------------------------- phone

class _CompactAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final UserProfile? user;
  final List<Widget>? actions;

  const _CompactAppBar({required this.title, required this.user, this.actions});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      titleSpacing: 0,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _LogoMark(size: 22),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textLight,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
      actions: [
        ...?actions,
        if (user != null) _UserMenuButton(user: user!),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _NavDrawer extends ConsumerWidget {
  final List<NavItem> items;
  final String path;
  final UserProfile? user;

  const _NavDrawer({required this.items, required this.path, required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      width: 292,
      backgroundColor: AppColors.primaryDark,
      child: SafeArea(
        child: _SidebarContents(
          items: items,
          path: path,
          user: user,
          onNavigate: (route) {
            Navigator.pop(context);
            context.go(route);
          },
          onSignOut: () {
            Navigator.pop(context);
            _signOut(ref);
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- desktop sidebar

class _Sidebar extends ConsumerWidget {
  final List<NavItem> items;
  final String path;
  final UserProfile? user;

  const _Sidebar({required this.items, required this.path, required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: 256,
      color: AppColors.primaryDark,
      child: SafeArea(
        right: false,
        child: _SidebarContents(
          items: items,
          path: path,
          user: user,
          onNavigate: context.go,
          onSignOut: () => _signOut(ref),
        ),
      ),
    );
  }
}

class _SidebarContents extends StatelessWidget {
  final List<NavItem> items;
  final String path;
  final UserProfile? user;
  final ValueChanged<String> onNavigate;
  final VoidCallback onSignOut;

  const _SidebarContents({
    required this.items,
    required this.path,
    required this.user,
    required this.onNavigate,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    // Profile lives in the user card at the bottom, not in the list.
    final listed = items.where((i) => i.route != '/profile').toList();
    final sections = <String, List<NavItem>>{};
    for (final item in listed) {
      sections.putIfAbsent(item.section, () => []).add(item);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            children: [
              const _LogoMark(size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      AppConfig.appName,
                      style: TextStyle(
                        color: AppColors.textLight,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      user?.role.displayName ?? '',
                      style: const TextStyle(color: AppColors.accentBright, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            children: [
              for (final entry in sections.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                  child: Text(
                    entry.key.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.textOnDarkMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                for (final item in entry.value)
                  _SidebarTile(
                    item: item,
                    selected: item.matches(path),
                    onTap: () => onNavigate(item.route),
                  ),
              ],
            ],
          ),
        ),
        if (user != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Material(
              color: AppColors.surfaceOnDark,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.borderOnDark),
              ),
              child: Column(
                children: [
                  ListTile(
                    onTap: () => onNavigate('/profile'),
                    dense: true,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    leading: FsAvatar(name: user!.name, radius: 17),
                    title: Text(
                      user!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      user!.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textOnDarkMuted, fontSize: 11.5),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.borderOnDark),
                  ListTile(
                    onTap: onSignOut,
                    dense: true,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    leading: const Icon(Icons.logout, size: 20, color: Color(0xFFFCA5A5)),
                    title: const Text('Sign out', style: TextStyle(color: Color(0xFFFCA5A5))),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SidebarTile extends StatelessWidget {
  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarTile({required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected ? AppColors.accent.withValues(alpha: 0.16) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          hoverColor: Colors.white.withValues(alpha: 0.06),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: selected
                ? const BoxDecoration(
                    border: Border(left: BorderSide(color: AppColors.accentBright, width: 3)),
                  )
                : null,
            child: Row(
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 20,
                  color: selected ? AppColors.accentBright : AppColors.textOnDarkMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: selected ? AppColors.textLight : AppColors.textOnDarkMuted,
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- tablet rail

class _Rail extends StatelessWidget {
  final List<NavItem> items;
  final String path;
  final UserProfile? user;

  const _Rail({required this.items, required this.path, required this.user});

  @override
  Widget build(BuildContext context) {
    final listed = items.where((i) => i.route != '/profile').toList();
    return Container(
      width: 76,
      color: AppColors.primaryDark,
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: 16),
            const _LogoMark(size: 26),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  for (final item in listed) _RailButton(item: item, selected: item.matches(path)),
                ],
              ),
            ),
            _RailButton(
              item: items.firstWhere((i) => i.route == '/profile'),
              selected: path.startsWith('/profile'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  final NavItem item;
  final bool selected;

  const _RailButton({required this.item, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: item.label,
      preferBelow: false,
      waitDuration: const Duration(milliseconds: 300),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        child: Material(
          color: selected ? AppColors.accent.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.go(item.route),
            child: SizedBox(
              height: 46,
              child: Icon(
                selected ? item.selectedIcon : item.icon,
                size: 22,
                color: selected ? AppColors.accentBright : AppColors.textOnDarkMuted,
                semanticLabel: item.label,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- wide top bar

class _WideTopBar extends StatelessWidget {
  final String title;
  final UserProfile? user;
  final List<Widget>? actions;

  const _WideTopBar({required this.title, required this.user, this.actions});

  @override
  Widget build(BuildContext context) {
    final size = ScreenSize.of(context);
    return Material(
      color: AppColors.surface,
      elevation: 0,
      child: Container(
        height: 64,
        padding: EdgeInsets.symmetric(horizontal: size.pagePadding),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.borderLight)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title == AppConfig.appName ? 'Dashboard' : title,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleLarge.copyWith(fontSize: 19),
              ),
            ),
            ...?actions,
            if (user != null) ...[const SizedBox(width: 8), _UserMenuButton(user: user!)],
          ],
        ),
      ),
    );
  }
}
