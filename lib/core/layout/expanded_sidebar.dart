import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/playlist_repository.dart';
import '../../features/channels/channels_providers.dart';
import '../strings.dart';
import '../theme/tokens.dart';
import '../widgets/focus_ring.dart';
import 'breakpoints.dart';

class ExpandedSidebar extends ConsumerWidget {
  const ExpandedSidebar({
    super.key,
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
                      if (selectedIndex != 0) onSelectTab(0);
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

class _SidebarNavTile extends StatefulWidget {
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
  State<_SidebarNavTile> createState() => _SidebarNavTileState();
}

class _SidebarNavTileState extends State<_SidebarNavTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return FocusRing(
      focused: _focused,
      radius: Radii.card,
      child: Material(
        color: widget.selected
            ? s.primary.withValues(alpha: 0.14)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(Radii.card),
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (v) {
            if (_focused != v) setState(() => _focused = v);
          },
          borderRadius: BorderRadius.circular(Radii.card),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            child: Row(
              children: [
                Icon(
                  widget.selected ? widget.selectedIcon : widget.icon,
                  size: 20,
                  color: widget.selected ? s.primary : s.onSurfaceVariant,
                ),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(
                      color: widget.selected ? s.primary : s.onSurface,
                      fontWeight: widget.selected
                          ? FontWeight.w600
                          : FontWeight.w400,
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

class _SidebarGroupTile extends StatefulWidget {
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
  State<_SidebarGroupTile> createState() => _SidebarGroupTileState();
}

class _SidebarGroupTileState extends State<_SidebarGroupTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.xs),
      child: FocusRing(
        focused: _focused,
        radius: Radii.card,
        child: Material(
          color: widget.selected ? s.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(Radii.card),
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: (v) {
              if (_focused != v) setState(() => _focused = v);
            },
            borderRadius: BorderRadius.circular(Radii.card),
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.md,
                vertical: Spacing.sm,
              ),
              child: Row(
                children: [
                  if (widget.selected) ...[
                    Icon(Icons.check, size: 16, color: s.onPrimary),
                    const SizedBox(width: Spacing.sm),
                  ],
                  Expanded(
                    child: Text(
                      widget.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodyMedium?.copyWith(
                        color: widget.selected ? s.onPrimary : s.onSurface,
                        fontWeight: widget.selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  Text(
                    '${widget.count}',
                    style: t.labelMedium?.copyWith(
                      color: widget.selected
                          ? s.onPrimary.withValues(alpha: 0.85)
                          : s.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
