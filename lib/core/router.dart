import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/channels/channels_screen.dart';
import '../features/favorites/favorites_screen.dart';
import '../features/player/player_screen.dart';
import '../features/settings/settings_screen.dart';
import 'layout/adaptive_shell.dart';
import 'theme/tokens.dart';

abstract final class AppRoutes {
  static const channels = '/channels';
  static const favorites = '/favorites';
  static const settings = '/settings';
  static const player = '/player/:id';

  static String playerFor(String id) => '/player/${Uri.encodeComponent(id)}';
}

CustomTransitionPage<void> _fadePage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  final disableAnimations = MediaQuery.disableAnimationsOf(context);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: disableAnimations ? Duration.zero : Motion.controlsIn,
    reverseTransitionDuration: disableAnimations
        ? Duration.zero
        : Motion.controlsIn,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (disableAnimations) return child;
      return FadeTransition(
        opacity: CurveTween(curve: Motion.curve).animate(animation),
        child: child,
      );
    },
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.channels,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdaptiveShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.channels,
                pageBuilder: (context, state) => _fadePage(
                  context: context,
                  state: state,
                  child: const ChannelsScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.favorites,
                pageBuilder: (context, state) => _fadePage(
                  context: context,
                  state: state,
                  child: const FavoritesScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                pageBuilder: (context, state) => _fadePage(
                  context: context,
                  state: state,
                  child: const SettingsScreen(),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.player,
        pageBuilder: (context, state) {
          final rawId = state.pathParameters['id'] ?? '';
          final channelId = Uri.decodeComponent(rawId);
          return _fadePage(
            context: context,
            state: state,
            child: PlayerScreen(channelId: channelId),
          );
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
