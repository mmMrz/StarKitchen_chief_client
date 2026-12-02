import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 轻量运行日志。
///
/// 两条去向：
/// 1. 控制台（`flutter run`），`scripts/run.ps1` 会把它同时写进项目 `logs/`；
/// 2. 手机上 `<应用文档目录>/logs/chef.log`，超过 1MB 轮转一份 `.1`，
///    方便装到手机后 `adb shell run-as com.starkitchen.chef cat files/logs/chef.log` 直接查。
///
/// 不引入日志框架，保持家庭项目依赖最小。
File? _logFile;

/// 在 `runApp` 前调用；失败也不影响主流程，只退回控制台日志。
Future<void> initLogger() async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final logDir = Directory('${dir.path}/logs');
    if (!logDir.existsSync()) {
      logDir.createSync(recursive: true);
    }
    final file = File('${logDir.path}/chef.log');
    if (file.existsSync() && file.lengthSync() > 1024 * 1024) {
      final rotated = File('${logDir.path}/chef.log.1');
      if (rotated.existsSync()) {
        rotated.deleteSync();
      }
      file.renameSync(rotated.path);
    }
    _logFile = file;
    _write('INFO', '日志启动，落盘 ${file.path}');
  } catch (e) {
    // ignore: avoid_print
    print('[logger] init failed: $e');
  }
}

void _write(String level, String message) {
  final now = DateTime.now().toIso8601String();
  final line = '[$now] $level $message';
  // ignore: avoid_print
  print(line);
  try {
    _logFile?.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
  } catch (_) {
    // 写盘失败不阻塞业务
  }
}

void logInfo(String message) => _write('INFO', message);

void logError(String message, Object error, [StackTrace? stackTrace]) {
  _write('ERROR', '$message: $error');
  if (stackTrace != null) {
    _write('ERROR', stackTrace.toString());
  }
}
