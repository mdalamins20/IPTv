import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';

class TrackSheetHeader extends StatelessWidget {
  const TrackSheetHeader({
    super.key,
    required this.title,
    required this.onClose,
  });

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.lg,
        Spacing.md,
        Spacing.sm,
        Spacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          IconButton(
            tooltip: AppStrings.close,
            onPressed: onClose,
            icon: Icon(Icons.close, color: s.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class TrackOptionTile extends StatelessWidget {
  const TrackOptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.lg,
            vertical: Spacing.sm,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: selected
                    ? Icon(Icons.check, size: 18, color: s.primary)
                    : null,
              ),
              const SizedBox(width: Spacing.sm),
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
              if (trailing != null) ...[
                const SizedBox(width: Spacing.sm),
                Text(trailing!, style: t.labelMedium),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String videoTrackLabel(VideoTrack track) {
  final h = track.h;
  if (h != null && h > 0) return '${h}p';
  final title = track.title?.trim() ?? '';
  if (title.isNotEmpty) return title;
  return 'Track ${track.id}';
}

String? videoBitrateLabel(int? bitrate) {
  if (bitrate == null || bitrate <= 0) return null;
  if (bitrate >= 1000000) {
    return '${(bitrate / 1000000).toStringAsFixed(1)} Mbps';
  }
  return '${(bitrate / 1000).round()} kbps';
}

String subtitleTrackLabel(SubtitleTrack track, int index) {
  final title = track.title?.trim() ?? '';
  final lang = track.language?.trim() ?? '';
  if (title.isNotEmpty && lang.isNotEmpty && !title.contains(lang)) {
    return '$title ($lang)';
  }
  if (title.isNotEmpty) return title;
  if (lang.isNotEmpty) return lang.toUpperCase();
  return 'Subtitle ${index + 1}';
}

String audioTrackLabel(AudioTrack track, int index) {
  final title = track.title?.trim() ?? '';
  final lang = track.language?.trim() ?? '';
  if (title.isNotEmpty) return title;
  if (lang.isNotEmpty) return lang.toUpperCase();
  return 'Audio ${index + 1}';
}
