import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'update_repository.dart';

/// Optional override to test automatic forced update checks in debug builds:
/// `flutter run --dart-define=FORCE_UPDATE_CHECK=true`
const bool kForceUpdateCheckInDebug = bool.fromEnvironment(
  'FORCE_UPDATE_CHECK',
  defaultValue: false,
);

enum UpdatePhase { idle, downloading, installing, permissionRequired, error }

class UpdateCheckState {
  const UpdateCheckState({
    this.checking = false,
    this.available,
    this.checkedOnce = false,
    this.phase = UpdatePhase.idle,
    this.progress,
    this.downloadedFilePath,
    this.errorMessage,
  });

  final bool checking;
  final UpdateRelease? available;
  final bool checkedOnce;
  final UpdatePhase phase;
  final UpdateDownloadProgress? progress;
  final String? downloadedFilePath;
  final String? errorMessage;

  bool get isUpdateRequired => available != null;

  UpdateCheckState copyWith({
    bool? checking,
    UpdateRelease? available,
    bool clearAvailable = false,
    bool? checkedOnce,
    UpdatePhase? phase,
    UpdateDownloadProgress? progress,
    bool clearProgress = false,
    String? downloadedFilePath,
    String? errorMessage,
    bool clearError = false,
  }) {
    return UpdateCheckState(
      checking: checking ?? this.checking,
      available: clearAvailable ? null : (available ?? this.available),
      checkedOnce: checkedOnce ?? this.checkedOnce,
      phase: phase ?? this.phase,
      progress: clearProgress ? null : (progress ?? this.progress),
      downloadedFilePath: downloadedFilePath ?? this.downloadedFilePath,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final updateRepositoryProvider = Provider<UpdateRepository>((ref) {
  return const UpdateRepository(
    enableAutoCheck: kReleaseMode || kForceUpdateCheckInDebug,
  );
});

final updateInstallerProvider = Provider<UpdateInstaller>((ref) {
  return const UpdateInstaller();
});

class UpdateCheckNotifier extends Notifier<UpdateCheckState> {
  @override
  UpdateCheckState build() {
    final repo = ref.watch(updateRepositoryProvider);
    if (repo.enableAutoCheck) {
      unawaited(_checkSilently(repo));
    }
    return const UpdateCheckState();
  }

  Future<UpdateRelease?> checkNow() async {
    if (state.checking) return state.available;
    state = state.copyWith(checking: true);
    final repo = ref.read(updateRepositoryProvider);
    final release = await repo.checkForUpdate();
    if (!ref.mounted) return release;
    state = state.copyWith(
      checking: false,
      available: release,
      clearAvailable: release == null,
      checkedOnce: true,
    );
    return release;
  }

  Future<void> startUpdate() async {
    final release = state.available;
    if (release == null || state.phase == UpdatePhase.downloading) return;

    final installer = ref.read(updateInstallerProvider);

    // Reuse already-downloaded APK after user grants Android install permission.
    final cachedPath = state.downloadedFilePath;
    if (cachedPath != null && File(cachedPath).existsSync()) {
      await _triggerInstall(installer, File(cachedPath), release);
      return;
    }

    state = state.copyWith(
      phase: UpdatePhase.downloading,
      progress: const UpdateDownloadProgress(receivedBytes: 0, totalBytes: -1),
      clearError: true,
    );

    try {
      final file = await installer.downloadRelease(
        release,
        onProgress: (p) {
          if (ref.mounted) state = state.copyWith(progress: p);
        },
      );
      if (!ref.mounted) return;
      state = state.copyWith(downloadedFilePath: file.path);
      await _triggerInstall(installer, file, release);
    } catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        phase: UpdatePhase.error,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> _triggerInstall(
    UpdateInstaller installer,
    File file,
    UpdateRelease release,
  ) async {
    state = state.copyWith(phase: UpdatePhase.installing, clearError: true);
    final outcome = await installer.installFile(file, release);
    if (!ref.mounted) return;
    switch (outcome) {
      case UpdateInstallOutcome.permissionRequired:
        state = state.copyWith(phase: UpdatePhase.permissionRequired);
      case UpdateInstallOutcome.failed:
        state = state.copyWith(phase: UpdatePhase.error);
      case UpdateInstallOutcome.started:
      case UpdateInstallOutcome.restarting:
      case UpdateInstallOutcome.openedExternally:
        state = state.copyWith(phase: UpdatePhase.installing);
    }
  }

  Future<void> _checkSilently(UpdateRepository repo) async {
    final release = await repo.checkForUpdate();
    if (release != null && ref.mounted) {
      state = state.copyWith(available: release, checkedOnce: true);
    }
  }
}

final updateCheckProvider =
    NotifierProvider<UpdateCheckNotifier, UpdateCheckState>(
      UpdateCheckNotifier.new,
    );
