import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

final _digitKeys = <LogicalKeyboardKey, String>{
  LogicalKeyboardKey.digit0: '0',
  LogicalKeyboardKey.digit1: '1',
  LogicalKeyboardKey.digit2: '2',
  LogicalKeyboardKey.digit3: '3',
  LogicalKeyboardKey.digit4: '4',
  LogicalKeyboardKey.digit5: '5',
  LogicalKeyboardKey.digit6: '6',
  LogicalKeyboardKey.digit7: '7',
  LogicalKeyboardKey.digit8: '8',
  LogicalKeyboardKey.digit9: '9',
  LogicalKeyboardKey.numpad0: '0',
  LogicalKeyboardKey.numpad1: '1',
  LogicalKeyboardKey.numpad2: '2',
  LogicalKeyboardKey.numpad3: '3',
  LogicalKeyboardKey.numpad4: '4',
  LogicalKeyboardKey.numpad5: '5',
  LogicalKeyboardKey.numpad6: '6',
  LogicalKeyboardKey.numpad7: '7',
  LogicalKeyboardKey.numpad8: '8',
  LogicalKeyboardKey.numpad9: '9',
};

class PlayerShortcutCallbacks {
  const PlayerShortcutCallbacks({
    required this.onDigit,
    required this.onPlayPause,
    required this.onToggleFullscreen,
    required this.onEscape,
    required this.onPreviousChannel,
    required this.onNextChannel,
    required this.onToggleMute,
    required this.onVolumeDown,
    required this.onVolumeUp,
    required this.onTogglePip,
    required this.onCycleAspect,
    required this.onOpenRemote,
    required this.onToggleChannels,
    required this.onOpenSubtitles,
    required this.onOpenQuality,
    required this.onShowShortcuts,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onPlayPause;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onEscape;
  final VoidCallback onPreviousChannel;
  final VoidCallback onNextChannel;
  final VoidCallback onToggleMute;
  final VoidCallback onVolumeDown;
  final VoidCallback onVolumeUp;
  final VoidCallback onTogglePip;
  final VoidCallback onCycleAspect;
  final VoidCallback onOpenRemote;
  final VoidCallback onToggleChannels;
  final VoidCallback onOpenSubtitles;
  final VoidCallback onOpenQuality;
  final VoidCallback onShowShortcuts;
}

KeyEventResult handlePlayerKeyEvent(
  KeyEvent event,
  PlayerShortcutCallbacks callbacks,
) {
  if (event is! KeyDownEvent) return KeyEventResult.ignored;
  final key = event.logicalKey;

  final digit = _digitKeys[key];
  if (digit != null) {
    callbacks.onDigit(digit);
    return KeyEventResult.handled;
  }

  if (key == LogicalKeyboardKey.space) {
    callbacks.onPlayPause();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyF) {
    callbacks.onToggleFullscreen();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.escape) {
    callbacks.onEscape();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.pageUp) {
    callbacks.onPreviousChannel();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.arrowDown ||
      key == LogicalKeyboardKey.pageDown) {
    callbacks.onNextChannel();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyM) {
    callbacks.onToggleMute();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.arrowLeft) {
    callbacks.onVolumeDown();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.arrowRight) {
    callbacks.onVolumeUp();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyP) {
    callbacks.onTogglePip();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyA) {
    callbacks.onCycleAspect();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyR) {
    callbacks.onOpenRemote();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyC) {
    callbacks.onToggleChannels();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyS) {
    callbacks.onOpenSubtitles();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyQ) {
    callbacks.onOpenQuality();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyH || key == LogicalKeyboardKey.question) {
    callbacks.onShowShortcuts();
    return KeyEventResult.handled;
  }

  return KeyEventResult.ignored;
}
