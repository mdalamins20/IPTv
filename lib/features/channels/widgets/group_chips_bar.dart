import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/focus_ring.dart';
import '../../../data/channel.dart';

class GroupChipsBar extends StatelessWidget {
  const GroupChipsBar({
    super.key,
    required this.groups,
    required this.selectedGroup,
    required this.onSelected,
  });

  final List<ChannelGroup> groups;
  final String? selectedGroup;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.lg,
          vertical: Spacing.xs,
        ),
        itemCount: groups.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: Spacing.sm),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final label = isAll ? AppStrings.allGroups : groups[index - 1].name;
          final selected = isAll
              ? selectedGroup == null
              : selectedGroup == label;

          return _GroupChip(
            label: label,
            selected: selected,
            onTap: () => onSelected(isAll ? null : label),
          );
        },
      ),
    );
  }
}

class _GroupChip extends StatefulWidget {
  const _GroupChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_GroupChip> createState() => _GroupChipState();
}

class _GroupChipState extends State<_GroupChip> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return FocusRing(
      focused: _focused,
      radius: Radii.chip,
      child: Semantics(
        button: true,
        selected: widget.selected,
        label: widget.label,
        child: Material(
          color: widget.selected ? s.primary : s.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(Radii.chip),
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: (value) {
              if (_focused != value) {
                setState(() => _focused = value);
              }
            },
            borderRadius: BorderRadius.circular(Radii.chip),
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md + 2),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.selected) ...[
                    Icon(Icons.check, size: 15, color: s.onPrimary),
                    const SizedBox(width: Spacing.xs),
                  ],
                  Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(
                      color: widget.selected ? s.onPrimary : s.onSurface,
                      fontWeight: widget.selected
                          ? FontWeight.w600
                          : FontWeight.w400,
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
