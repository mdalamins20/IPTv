import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

class ChannelLogo extends StatelessWidget {
  const ChannelLogo({
    super.key,
    required this.url,
    required this.name,
    this.memCacheWidth = 240,
  });

  final String? url;
  final String name;
  final int memCacheWidth;

  @override
  Widget build(BuildContext context) {
    final initials = _InitialsTile(initials: _extractInitials(name));
    final imageUrl = url;
    if (imageUrl == null || imageUrl.isEmpty) {
      return initials;
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.contain,
      memCacheWidth: memCacheWidth,
      fadeInDuration: Motion.fast,
      fadeOutDuration: Duration.zero,
      placeholder: (_, _) => initials,
      errorWidget: (_, _, _) => initials,
    );
  }

  static String _extractInitials(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '?';
    final words = trimmed.split(RegExp(r'\s+'));
    if (words.length >= 2) {
      final first = words[0].characters.take(1).toString();
      final second = words[1].characters.take(1).toString();
      return '$first$second'.toUpperCase();
    }
    return trimmed.characters.take(2).toString().toUpperCase();
  }
}

class _InitialsTile extends StatelessWidget {
  const _InitialsTile({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Center(
      child: Text(
        initials,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: t.titleMedium?.copyWith(
          color: s.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
