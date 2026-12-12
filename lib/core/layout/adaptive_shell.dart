import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/playlist_repository.dart';
import '../../features/channels/channels_providers.dart';
import '../strings.dart';
import '../theme/tokens.dart';
import 'breakpoints.dart';

class AdaptiveShell extends ConsumerWidget {
  const AdaptiveShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelectTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final size = screenSizeOf(width);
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
              _ExpandedSidebar(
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

class _ExpandedSidebar extends ConsumerWidget {
  const _ExpandedSidebar({
    required this.selectedIndex,
    required this.onSelectTab,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final playlist = ref.watch(playlistProvider).asData?.value;
    final selectedGroup = ref.watch(selectedGroupProvider);

    return Container(
      width: kSidebarWidth,
      decoration: BoxDecoration(
        color: s.surface,
        border: Border(right: BorderSide(color: s.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Spacing.lg,
              Spacing.lg,
              Spacing.lg,
              Spacing.md,
            ),
            child: Text(AppStrings.appName, style: t.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
            child: Column(
              children: [
                _SidebarNavTile(
                  icon: Icons.tv_outlined,
                  selectedIcon: Icons.tv,
                  label: AppStrings.navChannels,
                  selected: selectedIndex == 0,
                  onTap: () => onSelectTab(0),
                ),
                const SizedBox(height: Spacing.xs),
                _SidebarNavTile(
                  icon: Icons.favorite_outline,
                  selectedIcon: Icons.favorite,
                  label: AppStrings.navFavorites,
                  selected: selectedIndex == 1,
                  onTap: () => onSelectTab(1),
                ),
                const SizedBox(height: Spacing.xs),
                _SidebarNavTile(
                  icon: Icons.settings_outlined,
                  selectedIcon: Icons.settings,
                  label: AppStrings.navSettings,
                  selected: selectedIndex == 2,
                  onTap: () => onSelectTab(2),
                ),
              ],
            ),
          ),
          if (playlist != null) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: Spacing.md),
              child: Divider(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.lg,
                0,
                Spacing.lg,
                Spacing.sm,
              ),
              child: Text(AppStrings.groupsHeading, style: t.bodySmall),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  Spacing.sm,
                  0,
                  Spacing.sm,
                  Spacing.lg,
                ),
                itemCount: playlist.groups.length + 1,
                itemBuilder: (context, index) {
                  final isAll = index == 0;
                  final name = isAll
                      ? AppStrings.allGroups
                      : playlist.groups[index - 1].name;
                  final count = isAll
                      ? playlist.channels.length
                      : playlist.groups[index - 1].count;
                  final isSelected =
                      selectedIndex == 0 &&
                      (isAll ? selectedGroup == null : selectedGroup == name);

                  return _SidebarGroupTile(
                    name: name,
                    count: count,
                    selected: isSelected,
                    onTap: () {
                      ref
                          .read(selectedGroupProvider.notifier)
                          .select(isAll ? null : name);
                      if (selectedIndex != 0) {
                        onSelectTab(0);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  const _SidebarNavTile({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Material(
      color: selected ? s.primary.withValues(alpha: 0.14) : Colors.transparent,
      borderRadius: BorderRadius.circular(Radii.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.card),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: Row(
            children: [
              Icon(
                selected ? selectedIcon : icon,
                size: 20,
                color: selected ? s.primary : s.onSurfaceVariant,
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyMedium?.copyWith(
                    color: selected ? s.primary : s.onSurface,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarGroupTile extends StatelessWidget {
  const _SidebarGroupTile({
    required this.name,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.xs),
      child: Material(
        color: selected ? s.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(Radii.card),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radii.card),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md,
              vertical: Spacing.sm,
            ),
            child: Row(
              children: [
                if (selected) ...[
                  Icon(Icons.check, size: 16, color: s.onPrimary),
                  const SizedBox(width: Spacing.sm),
                ],
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(
                      color: selected ? s.onPrimary : s.onSurface,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                Text(
                  '$count',
                  style: t.labelMedium?.copyWith(
                    color: selected
                        ? s.onPrimary.withValues(alpha: 0.85)
                        : s.onSurfaceVariant,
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
