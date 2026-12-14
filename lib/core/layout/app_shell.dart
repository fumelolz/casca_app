import 'dart:math' as math;

import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/layout/fullscreen_controller.dart';
import 'package:casca_app/core/layout/mobile_bottom_bar.dart';
import 'package:casca_app/core/layout/mobile_drawer.dart';
import 'package:casca_app/core/layout/preferences_nav.dart';
import 'package:casca_app/core/layout/sidebar.dart';
import 'package:casca_app/core/layout/sidebar_controller.dart';
import 'package:casca_app/core/layout/topbar.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/core/routing/navigation_history.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _drawerMaxWidth = 300;
const double _drawerWidthFactor = 0.85;
const Duration _transition = Duration(milliseconds: 250);

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _history = NavigationHistory();
  final _pageKey = GlobalKey();

  String get location => widget.location;

  @override
  void initState() {
    super.initState();
    _history.visit(location);
  }

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != location) _history.visit(location);
  }

  void _goBack(bool drawerOpen) {
    if (drawerOpen) {
      ref.read(sidebarProvider.notifier).closeMobile();
      return;
    }
    final previous = _history.previous;
    if (previous != null) context.go(previous);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final sidebar = ref.watch(sidebarProvider);
    final canExit = !sidebar.mobileOpen && _history.previous == null;
    final fullscreen =
        ref.watch(fullscreenProvider) && location == AppRoutes.pos;

    final shell = LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth <= mobileBreakpoint;

        if (!isMobile && sidebar.mobileOpen) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => ref.read(sidebarProvider.notifier).closeMobile(),
          );
        }

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                ref.read(sidebarProvider.notifier).closeMobile(),
          },
          child: Material(
            color: colors.background,
            child: fullscreen
                ? _buildFullscreen(isMobile: isMobile)
                : isMobile
                ? _buildMobile(context, sidebar, constraints.maxWidth)
                : _buildDesktop(sidebar),
          ),
        );
      },
    );

    return PopScope(
      canPop: canExit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack(sidebar.mobileOpen);
      },
      child: shell,
    );
  }

  Widget get _page => KeyedSubtree(key: _pageKey, child: widget.child);

  Widget _buildFullscreen({required bool isMobile}) {
    final page = ClipRect(child: _page);
    return isMobile ? SafeArea(child: page) : page;
  }

  Widget _buildPage({required bool isMobile}) {
    final page = Expanded(
      child: ClipRect(
        child: isMobile
            ? SafeArea(top: false, bottom: false, child: _page)
            : _page,
      ),
    );

    return isMobile
        ? Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PreferencesNav(location: location, isMobile: true),
                page,
              ],
            ),
          )
        : Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PreferencesNav(location: location, isMobile: false),
                page,
              ],
            ),
          );
  }

  Widget _buildDesktop(SidebarState sidebar) {
    final width = sidebar.collapsed ? sidebarCompactWidth : sidebarWidth;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedContainer(
          duration: _transition,
          curve: Curves.ease,
          width: width,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: width,
              maxWidth: width,
              child: Sidebar(
                location: location,
                compact: sidebar.collapsed,
                isMobile: false,
              ),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Topbar(isMobile: false),
              _buildPage(isMobile: false),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobile(
    BuildContext context,
    SidebarState sidebar,
    double screenWidth,
  ) {
    final drawerWidth = math.min(
      _drawerMaxWidth,
      screenWidth * _drawerWidthFactor,
    );
    final open = sidebar.mobileOpen;
    final insets = MediaQuery.paddingOf(context);
    final showBar = !AppRoutes.isFormRoute(location);
    final barExtent = showBar ? mobileBottomBarExtent(insets.bottom) : 0.0;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Topbar(isMobile: true, insets: insets),
            _buildPage(isMobile: true),
            SizedBox(height: math.max(barExtent, keyboard)),
          ],
        ),
        if (showBar)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MobileBottomBar(
              location: location,
              bottomInset: insets.bottom,
            ),
          ),
        Positioned(
          top: topbarHeight + insets.top,
          left: 0,
          right: 0,
          bottom: 0,
          child: MobileDrawer(
            open: open,
            width: drawerWidth,
            onOpen: ref.read(sidebarProvider.notifier).openMobile,
            onClose: ref.read(sidebarProvider.notifier).closeMobile,
            child: Sidebar(
              location: location,
              compact: false,
              isMobile: true,
              bottomInset: insets.bottom,
            ),
          ),
        ),
      ],
    );
  }
}
