import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../strings.dart';
import '../theme/tokens.dart';
import 'breakpoints.dart';
import 'expanded_sidebar.dart';

class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelectTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = screenSizeOf(MediaQuery.sizeOf(context).width);
    final s = Theme.of(context).colorScheme;

    return switch (size) {
      ScreenSize.compact => Scaffold(
        body: SafeArea(bottom: false, child: navigationShell),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: s.surface,
            border: Border(top: BorderSide(color: s.outlineVariant)),
          ),
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onSelectTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.tv_outlined),
                selectedIcon: Icon(Icons.tv),
                label: AppStrings.navChannels,
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_outline),
                selectedIcon: Icon(Icons.favorite),
                label: AppStrings.navFavorites,
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: AppStrings.navSettings,
              ),
            ],
          ),
        ),
      ),
      ScreenSize.medium => Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: s.surface,
                  border: Border(right: BorderSide(color: s.outlineVariant)),
                ),
                child: NavigationRail(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _onSelectTab,
                  labelType: NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: Spacing.md),
                    child: Text(
                      AppStrings.appName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.tv_outlined),
                      selectedIcon: Icon(Icons.tv),
                      label: Text(AppStrings.navChannels),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.favorite_outline),
                      selectedIcon: Icon(Icons.favorite),
                      label: Text(AppStrings.navFavorites),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings),
                      label: Text(AppStrings.navSettings),
                    ),
                  ],
                ),
              ),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      ),
      ScreenSize.expanded => Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              ExpandedSidebar(
                selectedIndex: navigationShell.currentIndex,
                onSelectTab: _onSelectTab,
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: kContentMaxWidth,
                    ),
                    child: navigationShell,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    };
  }
}
