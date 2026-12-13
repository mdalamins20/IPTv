import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import '../../data/channel.dart';

Channel? stepPlaylistChannel(
  List<Channel>? channels,
  Channel? current,
  int delta,
) {
  if (channels == null || channels.isEmpty || current == null) return null;
  final index = channels.indexWhere((c) => c.id == current.id);
  if (index < 0) return null;
  return channels[(index + delta) % channels.length];
}

bool get isDesktopPlayerPlatform => switch (defaultTargetPlatform) {
  TargetPlatform.linux ||
  TargetPlatform.macOS ||
  TargetPlatform.windows => true,
  _ => false,
};

bool get isMobilePlayerPlatform => switch (defaultTargetPlatform) {
  TargetPlatform.android || TargetPlatform.iOS => true,
  _ => false,
};

/// Best-effort wrappers for platform window, orientation, and mini-PiP calls.
Future<void> enterMobilePlayerMode() async {
  try {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  } catch (_) {}
}

Future<void> exitMobilePlayerMode() async {
  try {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  } catch (_) {}
}

Future<void> setDesktopFullscreen(bool fullscreen) async {
  try {
    await windowManager.setFullScreen(fullscreen);
  } catch (_) {}
}

/// Switches desktop window into a compact floating always-on-top mini-player.
Future<void> setDesktopPipMode(bool enabled) async {
  if (!isDesktopPlayerPlatform) return;
  try {
    if (enabled) {
      await windowManager.setFullScreen(false);
      await windowManager.setMinimumSize(const Size(320, 180));
      await windowManager.setSize(const Size(420, 236));
      await windowManager.setAlwaysOnTop(true);
    } else {
      await windowManager.setAlwaysOnTop(false);
      await windowManager.setMinimumSize(const Size(480, 640));
      await windowManager.setSize(const Size(1200, 760));
    }
  } catch (_) {}
}

Future<void> applyPlatformFullscreen(bool fullscreen) async {
  if (isDesktopPlayerPlatform) {
    await setDesktopFullscreen(fullscreen);
  } else if (isMobilePlayerPlatform) {
    await (fullscreen ? enterMobilePlayerMode() : exitMobilePlayerMode());
  }
}

void cleanupPlayerPlatform({
  required bool isInPip,
  required bool isFullscreen,
}) {
  if (isMobilePlayerPlatform) {
    exitMobilePlayerMode();
  } else if (isDesktopPlayerPlatform) {
    if (isInPip) setDesktopPipMode(false);
    if (isFullscreen) setDesktopFullscreen(false);
  }
}
