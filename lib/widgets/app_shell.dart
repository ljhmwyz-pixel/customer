import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// 底部导航外壳（适配一加 13 / ColorOS 15 磨砂玻璃底栏 + 线性马达触感）。
///
/// 四个 Tab 对应 PRD 的功能划分：今日待办、客户管理、开发漏斗、备份设置。
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: (isLight ? const Color(0xFFFFFFFF) : const Color(0xFF141619))
                  .withValues(alpha: isLight ? 0.88 : 0.86),
              border: Border(
                top: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                  width: 0.5,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: (index) {
                HapticFeedback.selectionClick();
                navigationShell.goBranch(
                  index,
                  // 再次点击当前 Tab 时回到该分支的初始页面
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.today_outlined),
                  selectedIcon: Icon(Icons.today_rounded),
                  label: '今日',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people_rounded),
                  label: '客户',
                ),
                NavigationDestination(
                  icon: Icon(Icons.filter_alt_outlined),
                  selectedIcon: Icon(Icons.filter_alt_rounded),
                  label: '漏斗',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: '我的',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
