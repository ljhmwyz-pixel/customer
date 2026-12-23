import 'package:flutter/material.dart';

import '../services/app_prefs.dart';

/// 全局明暗主题控制器，持久化到 [AppPrefs]。
class AppThemeController {
  AppThemeController._();

  static const _prefKey = 'theme_mode';

  static final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(
    ThemeMode.system,
  );

  static Future<void> load(AppPrefs prefs) async {
    try {
      final saved = await prefs.getString(_prefKey);
      mode.value = _parse(saved);
    } catch (_) {
      // 读取失败时回退到跟随系统，不阻塞启动。
    }
  }

  static Future<void> setMode(ThemeMode next, {AppPrefs? prefs}) async {
    mode.value = next;
    try {
      await (prefs ?? AppPrefs()).setString(_prefKey, next.name);
    } catch (_) {
      // 内存状态已更新，磁盘写入失败不影响界面切换。
    }
  }

  static ThemeMode _parse(String? raw) => switch (raw) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}
