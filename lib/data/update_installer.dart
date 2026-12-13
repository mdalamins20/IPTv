import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'platform_bridge.dart';
import 'update_repository.dart';

class UpdateDownloadProgress {
  const UpdateDownloadProgress({
    required this.receivedBytes,
    required this.totalBytes,
  });

  final int receivedBytes;
  final int totalBytes;

  double? get fraction =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;
}

enum UpdateInstallOutcome {
  started,
  permissionRequired,
  restarting,
  openedExternally,
  failed,
}

class UpdateInstaller {
  const UpdateInstaller({this.httpClient});

  final http.Client? httpClient;

  /// Downloads the platform release artifact locally inside the app, reporting
  /// byte-level progress.
  Future<File> downloadRelease(
    UpdateRelease release, {
    required ValueChanged<UpdateDownloadProgress> onProgress,
  }) async {
    final uri = Uri.parse(release.downloadUrl);
    final dir = await getTemporaryDirectory();
    final rawName = uri.pathSegments.isNotEmpty
        ? uri.pathSegments.last
        : 'iptv_update.bin';
    final safeName = rawName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final file = File('${dir.path}${Platform.pathSeparator}$safeName');

    final ownsClient = httpClient == null;
    final client = httpClient ?? http.Client();

    try {
      final request = http.Request('GET', uri)
        ..headers['User-Agent'] = 'iptv-updater';
      final response = await client.send(request);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }

      final total = response.contentLength ?? -1;
      var received = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          onProgress(
            UpdateDownloadProgress(receivedBytes: received, totalBytes: total),
          );
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      return file;
    } finally {
      if (ownsClient) client.close();
    }
  }

  /// Launches the native installer or self-update script for the active OS.
  Future<UpdateInstallOutcome> installFile(
    File file,
    UpdateRelease release,
  ) async {
    if (kIsWeb) return UpdateInstallOutcome.failed;

    if (Platform.isAndroid) {
      final status = await installAndroidApk(file.path);
      return switch (status) {
        'started' => UpdateInstallOutcome.started,
        'permission_required' => UpdateInstallOutcome.permissionRequired,
        _ => UpdateInstallOutcome.failed,
      };
    }

    if (Platform.isWindows) {
      return file.path.toLowerCase().endsWith('.exe')
          ? _installWindowsSetupExe(file)
          : _installWindowsZip(file);
    }
    if (Platform.isLinux) {
      return file.path.toLowerCase().endsWith('.deb')
          ? _openLinuxDeb(file)
          : _installLinuxTarball(file);
    }
    if (Platform.isMacOS) {
      return file.path.toLowerCase().endsWith('.dmg')
          ? _openMacOsDmg(file)
          : _installMacOsZip(file);
    }

    // iOS sandboxing forbids self-installing unsigned IPAs directly; open the
    // release URL externally for AltStore/Sideloadly/App Store handoff.
    final uri =
        Uri.tryParse(release.downloadUrl) ??
        Uri.tryParse(release.releasePageUrl);
    if (uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return UpdateInstallOutcome.openedExternally;
    }
    return UpdateInstallOutcome.failed;
  }

  Future<UpdateInstallOutcome> _installWindowsSetupExe(File setupExe) async {
    try {
      await Process.start(setupExe.path, const [
        '/SILENT',
        '/CLOSEAPPLICATIONS',
      ], mode: ProcessStartMode.detached);
      exitApplication();
      return UpdateInstallOutcome.restarting;
    } catch (_) {
      return UpdateInstallOutcome.failed;
    }
  }

  Future<UpdateInstallOutcome> _installWindowsZip(File zipFile) async {
    try {
      final exePath = Platform.resolvedExecutable;
      final appDir = File(exePath).parent.path;
      final tempDir = zipFile.parent.path;
      final script = File('$tempDir\\iptv_apply_update.ps1');
      final escapedZip = zipFile.path.replaceAll("'", "''");
      final escapedDir = appDir.replaceAll("'", "''");
      final escapedExe = exePath.replaceAll("'", "''");

      await script.writeAsString(
        'Start-Sleep -Seconds 2\n'
        'Wait-Process -Id $pid -ErrorAction SilentlyContinue\n'
        "Expand-Archive -Path '$escapedZip' -DestinationPath '$escapedDir' -Force\n"
        "Start-Process -FilePath '$escapedExe'\n",
      );

      await Process.start('powershell', [
        '-NoProfile',
        '-ExecutionPolicy',
        'Bypass',
        '-WindowStyle',
        'Hidden',
        '-File',
        script.path,
      ], mode: ProcessStartMode.detached);
      exitApplication();
      return UpdateInstallOutcome.restarting;
    } catch (_) {
      return UpdateInstallOutcome.failed;
    }
  }

  Future<UpdateInstallOutcome> _openLinuxDeb(File debFile) async {
    try {
      await Process.start('xdg-open', [
        debFile.path,
      ], mode: ProcessStartMode.detached);
      return UpdateInstallOutcome.started;
    } catch (_) {
      return UpdateInstallOutcome.failed;
    }
  }

  Future<UpdateInstallOutcome> _installLinuxTarball(File tarFile) async {
    try {
      final exePath = Platform.resolvedExecutable;
      final appDir = File(exePath).parent.path;
      final script = File('${tarFile.parent.path}/iptv_apply_update.sh');
      await script.writeAsString(
        '#!/bin/sh\n'
        'sleep 2\n'
        'tar -xzf "${tarFile.path}" --strip-components=1 -C "$appDir"\n'
        '"$exePath" &\n',
      );
      await Process.run('chmod', ['+x', script.path]);
      await Process.start('/bin/sh', [
        script.path,
      ], mode: ProcessStartMode.detached);
      exitApplication();
      return UpdateInstallOutcome.restarting;
    } catch (_) {
      return UpdateInstallOutcome.failed;
    }
  }

  Future<UpdateInstallOutcome> _openMacOsDmg(File dmgFile) async {
    try {
      await Process.start('open', [
        dmgFile.path,
      ], mode: ProcessStartMode.detached);
      return UpdateInstallOutcome.started;
    } catch (_) {
      return UpdateInstallOutcome.failed;
    }
  }

  Future<UpdateInstallOutcome> _installMacOsZip(File zipFile) async {
    try {
      final extractDir = Directory('${zipFile.parent.path}/iptv_macos_update');
      if (await extractDir.exists()) {
        await extractDir.delete(recursive: true);
      }
      await extractDir.create(recursive: true);
      final unzip = await Process.run('ditto', [
        '-x',
        '-k',
        zipFile.path,
        extractDir.path,
      ]);
      if (unzip.exitCode != 0) return UpdateInstallOutcome.failed;

      final updatedApp = '${extractDir.path}/iptv.app';
      await Process.start('open', [
        updatedApp,
      ], mode: ProcessStartMode.detached);
      exitApplication();
      return UpdateInstallOutcome.restarting;
    } catch (_) {
      return UpdateInstallOutcome.failed;
    }
  }
}
