import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme/tokens.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key, required this.channelId});

  final String channelId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InkColors.playerCanvas,
      body: Center(
        child: Text(
          '${AppStrings.navChannels}: $channelId',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: InkColors.playerOnOverlay),
        ),
      ),
    );
  }
}
