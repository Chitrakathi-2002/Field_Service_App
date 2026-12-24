import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_notifier.dart';
import '../../features/auth/data/auth_models.dart';
import '../../features/notifications/presentation/notification_bell.dart';
import '../../routing/app_routes.dart';
import '../config/app_config.dart';
import '../constants/app_assets.dart';
import '../layout/breakpoints.dart';
import '../navigation/nav_items.dart';
import '../theme/app_colors.dart';
import '../theme/app_icon_size.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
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

  /// Keeps the floating button clear of a bar at the bottom of [body] (the page numbers).
  final double fabLift;
  final double maxContentWidth;
  final List<Widget>? actions;

  const MainShellLayout({
    super.key,
    required this.body,
    this.title = AppConfig.appName,
    this.currentNavIndex = 0,
    this.floatingActionButton,
    this.fabLift = 0,
    this.maxContentWidth = ContentWidth.list,
    this.actions,
  });

  static const _fallbackRoutes = [
    AppRoutes.dashboard,
    AppRoutes.customers,
    AppRoutes.visits,
    AppRoutes.profile,
  ];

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
    final fab = floatingActionButton == null
        ? null
        : Padding(
            padding: EdgeInsets.only(bottom: fabLift),
            child: floatingActionButton,
          );

    if (size.isCompact) {
      final primary = items.where((i) => i.primary).toList();
      final selected = primary.indexWhere((i) => i.matches(path));
      return _BackToHome(
        isHome: path == AppRoutes.dashboard,
        builder: (scaffoldKey, onDrawerChanged) => Scaffold(
          key: scaffoldKey,
          onDrawerChanged: onDrawerChanged,
          appBar: _CompactAppBar(title: title, user: user, actions: actions),
          drawer: _NavDrawer(items: items, path: path, user: user),
          body: content,
          floatingActionButton: fab,
          bottomNavigationBar: NavigationBarTheme(
            // NavigationBar always marks one item. On a page that is not a primary destination
            // the marked item is drawn like the others, so "Home" does not look selected.
            data: selected >= 0
                ? NavigationBarTheme.of(context)
                : NavigationBarTheme.of(context).copyWith(
                    indicatorColor: AppColors.transparent,
                    labelTextStyle: WidgetStatePropertyAll(
                      AppTextStyles.caption.copyWith(fontWeight: FontWeight.w500),
                    ),
                    iconTheme: const WidgetStatePropertyAll(
                      IconThemeData(color: AppColors.textSecondary),
                    ),
                  ),
            // Five labels share the width of the phone: with very large letters "Customers"
            // would break in two, so the bar grows only a little.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.1,
              child: NavigationBar(
                height: 64,
                selectedIndex: selected < 0 ? 0 : selected,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (i) => context.go(primary[i].route),
                destinations: [
                  for (final item in primary)
                    NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(selected < 0 ? item.icon : item.selectedIcon),
                      label: item.shortLabel,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return _BackToHome(
      isHome: path == AppRoutes.dashboard,
      builder: (_, _) => Scaffold(
        floatingActionButton: fab,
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
                  Expanded(child: SafeArea(left: false, top: false, child: content)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The phone's Back button: closes the open menu, then returns to the dashboard, and leaves
/// the app only from there. A page opened on top of another one simply goes back to it.
class _BackToHome extends StatefulWidget {
  final bool isHome;
  final Widget Function(GlobalKey<ScaffoldState> key, ValueChanged<bool> onDrawerChanged) builder;

  const _BackToHome({required this.isHome, required this.builder});

  @override
  State<_BackToHome> createState() => _BackToHomeState();
}

class _BackToHomeState extends State<_BackToHome> {
  final _scaffold = GlobalKey<ScaffoldState>();
  bool _menuOpen = false;

  @override
  Widget build(BuildContext context) {
    final bottomPage = ModalRoute.of(context)?.isFirst ?? true;
    return PopScope(
      canPop: !_menuOpen && (widget.isHome || !bottomPage),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_menuOpen) {
          _scaffold.currentState?.closeDrawer();
        } else {
          context.go(AppRoutes.dashboard);
        }
      },
      child: widget.builder(_scaffold, (open) => setState(() => _menuOpen = open)),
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
        color: AppColors.white,
        borderRadius: BorderRadius.circular(size * 0.3), // scales with the mark
      ),
      child: Image.asset(
        AppAssets.logo,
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
      onSelected: (value) {
        if (value == 'profile') context.go(AppRoutes.profile);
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
            title: Text('Sign out'),
            textColor: AppColors.error,
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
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
          const SizedBox(width: AppSpacing.smPlus),
          Flexible(
            child: Text(title, overflow: TextOverflow.ellipsis, style: AppTextStyles.appBarTitle),
          ),
        ],
      ),
      actions: [
        ...?actions,
        if (user != null) const NotificationBell(),
        if (user != null) _UserMenuButton(user: user!),
        const SizedBox(width: AppSpacing.sm),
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
      // The camera cut-out of a sideways phone is added to the width, not taken from it.
      width: 256 + MediaQuery.paddingOf(context).left,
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
    final listed = items.where((i) => i.route != AppRoutes.profile).toList();
    final sections = <String, List<NavItem>>{};
    for (final item in listed) {
      sections.putIfAbsent(item.section, () => []).add(item);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              const _LogoMark(size: 28),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppConfig.appName,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.textLight,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      user?.role.displayName ?? '',
                      style: AppTextStyles.badge.copyWith(
                        color: AppColors.accentBright,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.md,
            ),
            children: [
              for (final entry in sections.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.mdPlus,
                    AppSpacing.md,
                    6,
                  ),
                  child: Text(
                    entry.key.toUpperCase(),
                    style: AppTextStyles.overline.copyWith(color: AppColors.textOnDarkMuted),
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
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
            child: Material(
              color: AppColors.surfaceOnDark,
              clipBehavior: Clip.antiAlias,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.mdAll,
                side: BorderSide(color: AppColors.borderOnDark),
              ),
              child: Column(
                children: [
                  ListTile(
                    onTap: () => onNavigate(AppRoutes.profile),
                    dense: true,
                    leading: FsAvatar(name: user!.name, radius: 17),
                    title: Text(
                      user!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleSmall.copyWith(color: AppColors.textLight),
                    ),
                    subtitle: Text(
                      user!.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.badge.copyWith(
                        color: AppColors.textOnDarkMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.borderOnDark),
                  ListTile(
                    onTap: onSignOut,
                    dense: true,
                    leading: const Icon(
                      Icons.logout,
                      size: AppIconSize.md,
                      color: AppColors.errorOnDark,
                    ),
                    title: const Text('Sign out'),
                    textColor: AppColors.errorOnDark,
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
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Material(
        color: selected ? AppColors.accentTint16 : AppColors.transparent,
        borderRadius: AppRadius.smAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: AppColors.hoverOnDark,
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: selected
                ? const BoxDecoration(
                    border: Border(left: BorderSide(color: AppColors.accentBright, width: 3)),
                  )
                : null,
            child: Row(
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: AppIconSize.md,
                  color: selected ? AppColors.accentBright : AppColors.textOnDarkMuted,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    item.label,
                    style: AppTextStyles.navLabel.copyWith(
                      color: selected ? AppColors.textLight : AppColors.textOnDarkMuted,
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
    final listed = items.where((i) => i.route != AppRoutes.profile).toList();
    return Container(
      // The camera cut-out of a sideways phone is added to the width, not taken from it.
      width: 76 + MediaQuery.paddingOf(context).left,
      color: AppColors.primaryDark,
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.lg),
            const _LogoMark(size: 26),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                children: [
                  for (final item in listed) _RailButton(item: item, selected: item.matches(path)),
                ],
              ),
            ),
            _RailButton(
              item: items.firstWhere((i) => i.route == AppRoutes.profile),
              selected: path.startsWith(AppRoutes.profile),
            ),
            const SizedBox(height: AppSpacing.md),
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
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 3),
        child: Material(
          color: selected ? AppColors.accentTint18 : AppColors.transparent,
          borderRadius: AppRadius.mdAll,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            hoverColor: AppColors.hoverOnDark,
            onTap: () => context.go(item.route),
            child: SizedBox(
              height: 46,
              child: Icon(
                selected ? item.selectedIcon : item.icon,
                size: AppIconSize.lg,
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
    final insets = MediaQuery.paddingOf(context);
    // On a sideways phone the clock sits over the dark menu and the battery over this bar, so
    // the strip behind them is dark all the way across.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: AppColors.surface,
        elevation: 0,
        child: Container(
          padding: EdgeInsets.only(right: insets.right),
          decoration: BoxDecoration(
            border: insets.top > 0
                ? Border(
                    top: BorderSide(color: AppColors.primaryDark, width: insets.top),
                  )
                : null,
          ),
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
                    style: AppTextStyles.pageTitle,
                  ),
                ),
                ...?actions,
                if (user != null) ...[
                  const NotificationBell(),
                  const SizedBox(width: AppSpacing.sm),
                  _UserMenuButton(user: user!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
