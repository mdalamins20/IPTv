import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../widgets/focus_ring.dart';

class SidebarGroupTile extends StatefulWidget {
  const SidebarGroupTile({
    super.key,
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
  State<SidebarGroupTile> createState() => _SidebarGroupTileState();
}

class _SidebarGroupTileState extends State<SidebarGroupTile> {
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
