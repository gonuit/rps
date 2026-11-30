import 'dart:io' as io;
import 'package:rps/src/domain/domain.dart';

/// Default [Platform] backed by `dart:io`.
class SystemPlatform implements Platform {
  /// Creates a [SystemPlatform].
  const SystemPlatform();

  @override
  bool get isWindows => io.Platform.isWindows;

  @override
  bool get isMacOS => io.Platform.isMacOS;

  @override
  bool get isLinux => io.Platform.isLinux;

  @override
  String get operatingSystem => io.Platform.operatingSystem;
}
