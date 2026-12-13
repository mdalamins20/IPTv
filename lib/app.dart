import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/strings.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/tokens.dart';
import 'core/widgets/forced_update_dialog.dart';
import 'data/prefs_repository.dart';

class IptvApp extends ConsumerWidget {
  const IptvApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(lightScheme),
      darkTheme: buildTheme(darkScheme),
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        return ForcedUpdateGate(child: child ?? const SizedBox.shrink());
      },
    );
  }
}
