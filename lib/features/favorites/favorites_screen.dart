import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/widgets/state_views.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return EmptyStateView(
      icon: Icons.favorite_outline,
      title: AppStrings.noFavoritesTitle,
      body: AppStrings.noFavoritesBody,
      actionLabel: AppStrings.browseChannels,
      onAction: () => context.go(AppRoutes.channels),
    );
  }
}
