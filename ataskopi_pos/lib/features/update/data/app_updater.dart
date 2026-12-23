import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Attached to the newest GitHub release by scripts/release-pos.sh.
const _manifestUrl = String.fromEnvironment(
  'UPDATE_MANIFEST_URL',
  defaultValue: 'https://github.com/adydhermawan/ataskopi/releases/latest/download/version.json',
);

class AppRelease {
  const AppRelease({required this.versionCode, required this.versionName, required this.apkUrl});

  factory AppRelease.fromJson(Map<String, dynamic> json) => AppRelease(
        versionCode: json['versionCode'] as int,
        versionName: json['versionName'] as String,
        apkUrl: json['apkUrl'] as String,
      );

  final int versionCode;
  final String versionName;
  final String apkUrl;
}

/// Downloads a newer APK and hands it to the Android installer. Android only
/// accepts it when it is signed with the same key as the installed app.
class AppUpdater {
  static const _channel = MethodChannel('ataskopi/updater');

  /// Null when this phone already runs the newest release.
  Future<AppRelease?> check() async {
    final response = await http.get(Uri.parse(_manifestUrl)).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw HttpException('Info versi tidak bisa diambil (${response.statusCode})');
    }
    final release = AppRelease.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    final installed = await _channel.invokeMethod<int>('versionCode');
    return release.versionCode > installed! ? release : null;
  }

  /// Returns the path of the downloaded APK.
  Future<String> download(AppRelease release, void Function(double? progress) onProgress) async {
    final dir = await _channel.invokeMethod<String>('updateDir');
    final file = File('$dir/kasir-${release.versionCode}.apk');
    if (await file.exists()) return file.path;

    // Written under another name, so a broken download is never installed.
    final partial = File('${file.path}.part');
    final client = http.Client();
    try {
      final response = await client
          .send(http.Request('GET', Uri.parse(release.apkUrl)))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw HttpException('Unduhan gagal (${response.statusCode})');
      }
      final total = response.contentLength;
      var received = 0;
      final sink = partial.openWrite();
      try {
        await for (final chunk in response.stream.timeout(const Duration(seconds: 30))) {
          sink.add(chunk);
          received += chunk.length;
          onProgress(total == null ? null : received / total);
        }
      } finally {
        await sink.close();
      }
      if (total != null && received != total) throw const HttpException('Unduhan terputus');
      await partial.rename(file.path);
      return file.path;
    } finally {
      client.close();
    }
  }

  /// False when Android still needs the "install unknown apps" permission; its
  /// settings page is opened and the cashier taps update again afterwards.
  Future<bool> install(String path) async =>
      (await _channel.invokeMethod<bool>('install', {'path': path}))!;
}
