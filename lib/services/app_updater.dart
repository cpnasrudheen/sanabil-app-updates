import 'dart:convert';
import 'dart:io';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.downloadUrl,
    required this.releaseNotes,
  });

  final String currentVersion;
  final String latestVersion;
  final String downloadUrl;
  final String releaseNotes;

  bool get updateAvailable => _compareVersions(latestVersion, currentVersion) > 0;
}

class AppUpdater {
  // Increase this value whenever you publish a new Windows release.
  static const String currentVersion = '1.0.3';
  static const String githubOwner = 'cpnasrudheen';
  static const String repository = 'sanabil-app-updates';
  static const String expectedAssetName = 'markaz_sanabilul_uloom_windows.zip';

  static Future<AppUpdateInfo> checkForUpdate() async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(
        'https://api.github.com/repos/$githubOwner/$repository/releases/latest',
      ));
      request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      request.headers.set(HttpHeaders.userAgentHeader, 'MarkazSanabilWindowsUpdater');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('GitHub returned HTTP ${response.statusCode}.');
      }

      final release = jsonDecode(body) as Map<String, dynamic>;
      final tag = (release['tag_name'] ?? '').toString();
      final version = tag.startsWith('v') ? tag.substring(1) : tag;
      final assets = (release['assets'] as List<dynamic>? ?? const []);
      Map<String, dynamic>? asset;
      for (final rawAsset in assets) {
        final item = rawAsset as Map<String, dynamic>;
        if (item['name'] == expectedAssetName) {
          asset = item;
          break;
        }
      }
      if (asset == null) {
        throw Exception('Release asset "$expectedAssetName" was not found.');
      }

      return AppUpdateInfo(
        currentVersion: currentVersion,
        latestVersion: version,
        downloadUrl: asset['browser_download_url'].toString(),
        releaseNotes: (release['body'] ?? '').toString(),
      );
    } finally {
      client.close(force: true);
    }
  }

  static Future<void> downloadAndInstall(
    AppUpdateInfo info, {
    required void Function(double progress) onProgress,
  }) async {
    if (!info.updateAvailable) {
      throw Exception('No update is available.');
    }
    if (!Platform.isWindows) {
      throw Exception('This updater is available for Windows only.');
    }

    final tempRoot = Directory('${Platform.environment['TEMP'] ?? Directory.systemTemp.path}\\MarkazSanabilUpdater');
    if (!await tempRoot.exists()) await tempRoot.create(recursive: true);
    final zipFile = File('${tempRoot.path}\\update.zip');
    final scriptFile = File('${tempRoot.path}\\install_update.ps1');

    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(info.downloadUrl));
      request.headers.set(HttpHeaders.userAgentHeader, 'MarkazSanabilWindowsUpdater');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Update download failed: HTTP ${response.statusCode}.');
      }

      final total = response.contentLength;
      var received = 0;
      final sink = zipFile.openWrite();
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress(received / total);
      }
      await sink.flush();
      await sink.close();
    } finally {
      client.close(force: true);
    }

    final executable = Platform.resolvedExecutable;
    final processId = pid;
    final script = r'''$ErrorActionPreference = 'Stop'
$zip = '__ZIP__'
$appExe = '__EXE__'
$pidToWait = __PID__
$tempRoot = Split-Path -Parent $zip
$target = Split-Path -Parent $appExe
$stage = Join-Path $tempRoot 'stage'
$backup = Join-Path $tempRoot 'previous'

try {
  if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
  if (Test-Path $backup) { Remove-Item $backup -Recurse -Force }
  New-Item -ItemType Directory -Path $stage -Force | Out-Null
  try { Wait-Process -Id $pidToWait -Timeout 60 -ErrorAction Stop } catch {}
  Expand-Archive -LiteralPath $zip -DestinationPath $stage -Force

  $newExe = Get-ChildItem -Path $stage -Filter (Split-Path -Leaf $appExe) -Recurse -File | Select-Object -First 1
  if ($null -eq $newExe) { throw 'The update ZIP does not contain the application EXE.' }
  $newRoot = $newExe.Directory.FullName

  # Preserve the old installation as a rollback copy.
  Copy-Item -Path $target -Destination $backup -Recurse -Force
  Get-ChildItem -Path $newRoot -Force | ForEach-Object {
    Copy-Item -Path $_.FullName -Destination $target -Recurse -Force
  }
  Start-Process -FilePath $appExe
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
} catch {
  Add-Content -Path (Join-Path $tempRoot 'update_error.txt') -Value $_.Exception.Message
  if (Test-Path $backup) {
    Get-ChildItem -Path $backup -Force | ForEach-Object {
      Copy-Item -Path $_.FullName -Destination $target -Recurse -Force
    }
    Start-Process -FilePath $appExe -ErrorAction SilentlyContinue
  }
}
''';
    final escapedZip = zipFile.path.replaceAll("'", "''");
    final escapedExe = executable.replaceAll("'", "''");
    final scriptText = script
        .replaceAll('__ZIP__', escapedZip)
        .replaceAll('__EXE__', escapedExe)
        .replaceAll('__PID__', processId.toString());
    await scriptFile.writeAsString(scriptText, flush: true);

    await Process.start(
      'powershell.exe',
      ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', scriptFile.path],
      mode: ProcessStartMode.detached,
      runInShell: true,
    );
    exit(0);
  }
}

int _compareVersions(String a, String b) {
  final aa = a.split('.').map((part) => int.tryParse(part) ?? 0).toList();
  final bb = b.split('.').map((part) => int.tryParse(part) ?? 0).toList();
  final length = aa.length > bb.length ? aa.length : bb.length;
  for (var i = 0; i < length; i++) {
    final x = i < aa.length ? aa[i] : 0;
    final y = i < bb.length ? bb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}
