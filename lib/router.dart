import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'providers/providers.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/track_detail/track_detail_screen.dart';
import 'screens/manage_tracks/track_form_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'theme/colors.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final isSplash = state.matchedLocation == '/splash';
      if (isSplash) return null;
      final isLoading = authState.isLoading;
      final isLoggedIn = authState.valueOrNull ?? false;
      final isAuthRoute = state.matchedLocation.startsWith('/auth');
      if (isLoading) return null;
      if (!isLoggedIn && !isAuthRoute) return '/auth/login';
      if (isLoggedIn && isAuthRoute) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/auth/login', builder: (_, _) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) =>
            _AppShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (_, _) => const DashboardScreen(),
            routes: [
              GoRoute(
                path: 'track/:id',
                builder: (_, state) =>
                    TrackDetailScreen(trackId: state.pathParameters['id']!),
              ),
              GoRoute(path: 'new', builder: (_, _) => const TrackFormScreen()),
              GoRoute(
                path: 'edit/:id',
                builder: (_, state) =>
                    TrackFormScreen(trackId: state.pathParameters['id']),
              ),
            ],
          ),
          GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
        ],
      ),
    ],
  );
});

class _AppShell extends StatelessWidget {
  final Widget child;
  final String location;
  const _AppShell({required this.child, required this.location});

  int get _currentIndex {
    if (location.startsWith('/settings')) return 1;
    return 0;
  }

  bool get _isDetail =>
      location.contains('/track/') ||
      location.contains('/dashboard/new') ||
      location.contains('/dashboard/edit');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: _isDetail ? null : _BottomNav(currentIndex: _currentIndex),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  const _BottomNav({required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.rwSurface,
        border: Border(top: BorderSide(color: context.rwBorder, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(icon: Icons.home_rounded, outlinedIcon: Icons.home_outlined, index: 0, currentIndex: currentIndex, onTap: () => context.go('/dashboard')),
              _NavItem(icon: Icons.settings_rounded, outlinedIcon: Icons.settings_outlined, index: 1, currentIndex: currentIndex, onTap: () => context.go('/settings')),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData outlinedIcon;
  final int index;
  final int currentIndex;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.outlinedIcon,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = index == currentIndex;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        height: 56,
        child: Center(
          child: Icon(
            selected ? icon : outlinedIcon,
            size: 26,
            color: selected ? RunwayColors.brand : context.rwTextSecondary,
          ),
        ),
      ),
    );
  }
}
