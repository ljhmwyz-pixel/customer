import 'package:flutter/foundation.dart';

import 'app_prefs.dart';

/// 记录最近一次成功导出备份的时间，用于在设置页提醒久未备份风险。
class BackupStatusController {
  BackupStatusController._();

  static const _prefKey = 'last_backup_at_ms';
  static const staleThresholdDays = 7;

  static final ValueNotifier<DateTime?> lastBackupAt =
      ValueNotifier<DateTime?>(null);

  static Future<void> load(AppPrefs prefs) async {
    try {
      final ms = await prefs.getInt(_prefKey);
      lastBackupAt.value = ms == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toLocal();
    } catch (_) {
      // 忽略读取失败，保持 null（视为未备份）。
    }
  }

  static Future<void> recordBackup({DateTime? at, AppPrefs? prefs}) async {
    final time = (at ?? DateTime.now()).toLocal();
    lastBackupAt.value = time;
    try {
      await (prefs ?? AppPrefs()).setInt(
        _prefKey,
        time.toUtc().millisecondsSinceEpoch,
      );
    } catch (_) {
      // 内存状态已更新，写盘失败不影响备份流程。
    }
  }

  static int? daysSinceLastBackup({DateTime? now}) {
    final last = lastBackupAt.value;
    if (last == null) return null;
    final current = (now ?? DateTime.now()).toLocal();
    final diff = current.difference(last).inDays;
    return diff < 0 ? 0 : diff;
  }

  static bool isStale({DateTime? now}) {
    final days = daysSinceLastBackup(now: now);
    return days == null || days >= staleThresholdDays;
  }

  static String summaryText({DateTime? now}) {
    final days = daysSinceLastBackup(now: now);
    if (days == null) return '尚未导出本机备份，建议尽快保存一份副本';
    if (days == 0) return '今天已完成本机备份';
    if (days >= staleThresholdDays) {
      return '距上次备份已过去 $days 天，建议尽快更新备份';
    }
    return '上次备份于 $days 天前';
  }
}
