// DSHOS built-in launch animation (default cold-start motion).
//
// Replaces the old whale leap and the retired liquid-glass film as the default
// launch motion: the 5.8 s skeuomorphic jelly launch film composed and exported
// in OpenMotion (project 3b1a59b9-1754-4643-a753-81c1a33d92d0, 1080x1920,
// 30 fps, H.264, no audio; poster = its first frame, the blue five-petal
// flower with the pink heart). It is
// packaged as a Flutter asset and materialised once into the app's
// `<support>/launch/` folder so the OHOS MediaKit launch-clip plugin
// (`dsh/launch_clip`, which only reads inside filesDir/launch) can play it as
// the native startup animation.
//
// This is the built-in default, not the user's "自定义启动画面" preference: no
// launch_custom SharedPreferences entry is written. A user-chosen launch
// screen still takes precedence in LaunchController.begin.

import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import 'custom_launch.dart';

abstract final class BuiltinLaunch {
  /// On OHOS the same film is played by the native launch page (`Index.ets`,
  /// ArkUI `Video`) as soon as the window appears, so the flower starts moving
  /// immediately instead of holding a still poster while the Flutter engine
  /// boots. The Dart overlay is skipped there; other platforms keep this path.
  static bool get nativeFilm => Platform.operatingSystem == 'ohos';

  static const videoAsset = 'assets/launch/dahos_skeuomorphic_launch.mp4';
  static const posterAsset = 'assets/launch/dahos_skeuomorphic_launch_poster.png';
  static const videoBytes = 3991203;
  static const posterBytes = 1080979;
  static const width = 1080;
  static const height = 1920;
  static const durationMs = 5800;
  static const _videoName = 'builtin-dahos-jelly-launch-v1.mp4';
  static const _posterName = 'builtin-dahos-jelly-launch-v1-poster.png';

  /// Loads (once, from the asset if needed) the built-in launch film and
  /// returns the descriptor LaunchMedia uses for its poster + native clip.
  /// Null when the assets cannot be read (tests, a platform without storage):
  /// the default painter then simply falls back to the old whale motion.
  static Future<CustomLaunch?> prepare() async {
    try {
      final support = await getApplicationSupportDirectory();
      final dir = Directory('${support.path}/launch');
      await dir.create(recursive: true);
      final video = File('${dir.path}/$_videoName');
      final poster = File('${dir.path}/$_posterName');
      if (!await _current(video, videoBytes)) {
        final data = await rootBundle.load(videoAsset);
        await video.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      }
      if (!await _current(poster, posterBytes)) {
        final data = await rootBundle.load(posterAsset);
        await poster.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      }
      return CustomLaunch(
        kind: LaunchMediaKind.video,
        path: video.path,
        poster: poster.path,
        width: width,
        height: height,
        fit: LaunchFit.fill,
        backdrop: LaunchBackdrop.auto,
        on: true,
        bytes: videoBytes,
        durationMs: durationMs,
        audio: false,
        sound: false,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<bool> _current(File file, int bytes) async {
    try {
      return await file.exists() && await file.length() == bytes;
    } catch (_) {
      return false;
    }
  }
}
