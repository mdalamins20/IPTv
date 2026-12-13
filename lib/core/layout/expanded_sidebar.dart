import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/playlist_repository.dart';
import '../../features/channels/channels_providers.dart';
import '../strings.dart';
import '../theme/tokens.dart';
import '../widgets/app_brand_mark.dart';
import '../widgets/focus_ring.dart';
import 'breakpoints.dart';
import 'sidebar_group_tile.dart';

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
          const Padding(
            padding: EdgeInsets.fromLTRB(
              Spacing.lg,
              Spacing.lg,
              Spacing.lg,
              Spacing.md,
            ),
            child: AppBrandMark(iconSize: 30),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
            child: Column(
              children: [
                _SidebarNavTile(
                  icon: Icons.live_tv_outlined,
                  selectedIcon: Icons.live_tv_rounded,
                  label: AppStrings.navChannels,
                  selected: selectedIndex == 0,
                  onTap: () => onSelectTab(0),
                ),
                const SizedBox(height: Spacing.xs),
                _SidebarNavTile(
                  icon: Icons.favorite_outline_rounded,
                  selectedIcon: Icons.favorite_rounded,
                  label: AppStrings.navFavorites,
                  selected: selectedIndex == 1,
                  onTap: () => onSelectTab(1),
                ),
                const SizedBox(height: Spacing.xs),
                _SidebarNavTile(
                  icon: Icons.settings_outlined,
                  selectedIcon: Icons.settings_rounded,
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

                  return SidebarGroupTile(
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
    final dur = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Motion.standard;

    return FocusRing(
      focused: _focused,
      radius: Radii.card,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(Radii.card),
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (v) {
            if (_focused != v) setState(() => _focused = v);
          },
          borderRadius: BorderRadius.circular(Radii.card),
          child: AnimatedContainer(
            duration: dur,
            curve: Motion.curve,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            decoration: BoxDecoration(
              color: widget.selected
                  ? s.primary.withValues(alpha: 0.14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(
                color: widget.selected
                    ? s.primary.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                AnimatedScale(
                  scale: widget.selected ? 1.12 : 1.0,
                  duration: dur,
                  curve: Curves.easeOutBack,
                  child: Icon(
                    widget.selected ? widget.selectedIcon : widget.icon,
                    size: 20,
                    color: widget.selected ? s.primary : s.onSurfaceVariant,
                  ),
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
                AnimatedContainer(
                  duration: dur,
                  curve: Motion.curve,
                  width: 3,
                  height: widget.selected ? 18 : 0,
                  decoration: BoxDecoration(
                    color: s.primary,
                    borderRadius: BorderRadius.circular(Radii.chip),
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
