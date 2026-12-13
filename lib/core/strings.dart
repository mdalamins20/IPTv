abstract final class AppStrings {
  static const appName = 'iptv';

  // Navigation
  static const navChannels = 'Channels';
  static const navFavorites = 'Favorites';
  static const navSettings = 'Settings';

  // Groups & Search
  static const allGroups = 'All';
  static const groupsHeading = 'Groups';
  static const searchPlaceholder = 'Search channels';
  static const clearSearch = 'Clear search';

  static String noSearchMatches(String query) =>
      'No channels match “$query”. Try a shorter name or pick another group.';

  // Continue watching
  static const continueWatching = 'Continue watching';

  // Favorites
  static const addToFavorites = 'Add to favorites';
  static const removeFromFavorites = 'Remove from favorites';
  static const addedToFavorites = 'Added to favorites';
  static const removedFromFavorites = 'Removed from favorites';
  static const noFavoritesTitle = 'No favorites yet';
  static const noFavoritesBody =
      'Tap the heart on any channel to keep it here.';
  static const browseChannels = 'Browse channels';

  // Playlist states
  static const playlistErrorTitle = "The playlist file couldn't be read.";
  static const tryAgain = 'Try again';
  static const emptyPlaylistTitle = 'No channels available';
  static const emptyPlaylistBody =
      'Add channels to assets/playlists/channels.m3u and rebuild.';

  // Player
  static const streamErrorTitle = "This channel isn't responding.";
  static const retry = 'Retry';
  static const nextChannel = 'Next channel';
  static const previousChannel = 'Previous channel';
  static const back = 'Back';
  static const play = 'Play';
  static const pause = 'Pause';
  static const mute = 'Mute';
  static const unmute = 'Unmute';
  static const volume = 'Volume';
  static const enterFullscreen = 'Enter fullscreen';
  static const exitFullscreen = 'Exit fullscreen';
  static const channelsPanel = 'Channels';
  static const close = 'Close';
  static const live = 'Live';
  static const brightness = 'Brightness';
  static const subtitles = 'Subtitles';
  static const subtitlesOff = 'Off';
  static const noSubtitlesAvailable =
      'No subtitles available for this channel.';
  static const videoQuality = 'Video quality';
  static const qualityAuto = 'Auto';
  static const audioTrack = 'Audio';
  static const playerSettings = 'Quality & display';
  static const pipMode = 'Picture-in-Picture';
  static const exitPip = 'Exit Picture-in-Picture';
  static const pipCue = 'Release for PiP';
  static const aspectRatio = 'Aspect ratio';
  static const aspectContain = 'Contain';
  static const aspectCover = 'Fill';
  static const aspect16x9 = '16:9';
  static const aspect4x3 = '4:3';
  static const aspectStretch = 'Stretch';
  static const remoteControl = 'Remote';
  static const remoteTune = 'Tune';
  static const remoteBackspace = 'Backspace';
  static const remoteChUp = 'Channel up';
  static const remoteChDown = 'Channel down';
  static const remoteVolUp = 'Volume up';
  static const remoteVolDown = 'Volume down';
  static const remoteNoMatch = 'No channel with that number';
  static const keyboardShortcuts = 'Keyboard shortcuts';
  static const channelNotFoundTitle = 'Channel not found';
  static const channelNotFoundBody =
      'This channel is not in the current playlist.';

  // Settings & About
  static const developerName = 'Muhammad Hasanat';
  static const developerRole = 'Developer';
  static const appearance = 'Appearance';
  static const theme = 'Theme';
  static const themeSystem = 'System';
  static const themeLight = 'Light';
  static const themeDark = 'Dark';
  static const dataSection = 'Data';
  static const refreshPlaylist = 'Refresh playlist';
  static const refreshPlaylistSubtitle =
      'Update Bangladesh, Pakistan, India, and Bengali channels from live sources.';
  static const refreshingPlaylist = 'Updating…';
  static const playlistUpdated = 'Playlist updated';
  static const playlistUpdateFailed =
      "Couldn't reach live sources. Using saved channels.";
  static const playlistSourceBundled = 'Bundled';
  static const clearFavorites = 'Clear favorites';
  static const clearFavoritesSubtitle = 'Remove all saved favorite channels.';
  static const clearRecents = 'Clear recents';
  static const clearRecentsSubtitle =
      'Remove your recently watched channel history.';
  static const favoritesCleared = 'Favorites cleared';
  static const recentsCleared = 'Recents cleared';
  static const cancel = 'Cancel';
  static const clear = 'Clear';
  static const confirmClearFavoritesTitle = 'Clear favorites';
  static const confirmClearFavoritesBody =
      'This removes every channel from your favorites list.';
  static const confirmClearRecentsTitle = 'Clear recents';
  static const confirmClearRecentsBody =
      'This clears your Continue watching list.';
  static const about = 'About';
  static const version = 'Version';
  static const checkForUpdates = 'Check for updates';
  static const checkForUpdatesSubtitle =
      'Check GitHub Releases for a newer app version.';
  static const checkingUpdates = 'Checking…';
  static const upToDate = 'Up to date';
  static const whatsNew = "What's new";
  static const updateAvailableBody = 'Bug fixes and performance improvements.';
  static const updateNow = 'Update now';
  static const installNow = 'Install now';
  static const downloadingUpdate = 'Downloading update…';
  static const installingUpdate = 'Installing update…';
  static const installPermissionHint =
      'Allow app installs from this source, then tap Install now.';
  static const updateDownloadFailed =
      'Download failed. Check your connection and try again.';
  static const updateRestartHint = 'Updating and restarting iptv…';
  static const license = 'License';
  static const mitLicense = 'MIT License';
  static const openSourceLicenses = 'Open-source licenses';
  static const openSourceLicensesSubtitle =
      'View licenses for bundled packages and fonts.';
  static const disclaimer = 'Disclaimer';
  static const disclaimerBody =
      'iptv is a player. It ships no content of its own and is not affiliated '
      'with any channel. Only bundle playlists you have the right to '
      'distribute, such as free-to-air or officially public streams. '
      'Responsibility for the playlist content lies with whoever builds and '
      'publishes the app. Note that app stores can reject apps that bundle '
      'streams they cannot verify.';

  // Helpers
  static String channelNumberLabel(int number) => number.toString();

  static String channelSemantics(int number, String name) =>
      'Channel $number, $name';

  static String updateRequiredTitle(String version) =>
      'Update required ($version)';

  static String formatMegabytes(int bytes) =>
      '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  static String lastUpdatedLabel(DateTime? syncedAt) {
    if (syncedAt == null) return playlistSourceBundled;
    final h = syncedAt.hour.toString().padLeft(2, '0');
    final m = syncedAt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
