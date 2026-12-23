import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../services/backup_status_controller.dart';
import '../../theme/semantic_colors.dart';
import '../../theme/theme_controller.dart';
import '../../theme/tokens.dart';

/// 设置页。外观、提醒、数据工具与导入导出分组集中展示。
class SettingsPage extends StatelessWidget {
  const SettingsPage({this.showSampleData = !kReleaseMode, super.key});

  final bool showSampleData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.s16,
          AppTokens.s8,
          AppTokens.s16,
          AppTokens.s24,
        ),
        children: [
          const _SettingsSectionTitle('提醒与自检'),
          _SettingsCard(
            children: [
              _SettingsTile(
                icon: Icons.notifications_active_outlined,
                title: '提醒权限',
                subtitle: '提醒不响时先来这里检查',
                onTap: () => context.go('/settings/reminder-permissions'),
              ),
              _SettingsTile(
                icon: Icons.history,
                title: '提醒记录',
                subtitle: '每条提醒的计划时间与实际触发时间',
                onTap: () => context.go('/settings/reminder-log'),
              ),
              _SettingsTile(
                icon: Icons.alarm_add_outlined,
                title: '提醒自检',
                subtitle: '排一条测试提醒，确认能准时响',
                onTap: () => context.go('/settings/reminder-test'),
                showDivider: false,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.s16),
          const _SettingsSectionTitle('数据与导入导出'),
          _SettingsCard(
            children: [
              _SettingsTile(
                icon: Icons.upload_file_outlined,
                title: '客户/联系人导入',
                subtitle: '下载 .xlsx 模板或从 Excel / CSV 批量导入',
                onTap: () => context.go('/settings/customer-contact-import'),
              ),
              _SettingsTile(
                icon: Icons.table_view_outlined,
                title: 'Excel 导出',
                subtitle: '生成并分享四张业务工作表',
                onTap: () => context.go('/settings/excel-export'),
              ),
              _SettingsTile(
                icon: Icons.backup_outlined,
                title: '备份与恢复',
                subtitle: '保存或恢复本机业务数据与附件',
                onTap: () => context.go('/settings/backup-restore'),
                showDivider: false,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.s16),
          const _SettingsSectionTitle('外观'),
          _SettingsCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppTokens.s12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.contrast_outlined,
                          size: 20,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: AppTokens.s8),
                        Text('主题模式', style: theme.textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: AppTokens.s12),
                    ValueListenableBuilder<ThemeMode>(
                      valueListenable: AppThemeController.mode,
                      builder: (context, mode, _) => SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          key: const ValueKey('settings-theme-mode'),
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('跟随系统'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('浅色'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('深色'),
                            ),
                          ],
                          selected: {mode},
                          onSelectionChanged: (selection) {
                            if (selection.isNotEmpty) {
                              AppThemeController.setMode(selection.first);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.s16),
          const _SettingsSectionTitle('帮助与数据说明'),
          _SettingsCard(
            children: [
              _SettingsTile(
                icon: Icons.menu_book_outlined,
                title: '使用说明',
                subtitle: '快速了解功能并开始试用',
                onTap: () => context.go('/settings/user-guide'),
                showDivider: showSampleData,
              ),
              if (showSampleData)
                _SettingsTile(
                  icon: Icons.science_outlined,
                  title: '示例数据',
                  subtitle: '导入或整体撤销业务示例',
                  onTap: () => context.go('/settings/sample-data'),
                  showDivider: false,
                ),
            ],
          ),
          const SizedBox(height: AppTokens.s16),
          ValueListenableBuilder<DateTime?>(
            valueListenable: BackupStatusController.lastBackupAt,
            builder: (context, _, _) {
              final stale = BackupStatusController.isStale();
              final semantic = AppSemanticColors.of(context);
              final accent = stale ? semantic.today : scheme.primary;
              return Material(
                color: accent.withValues(alpha: 0.08),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.r8),
                  side: BorderSide(color: accent.withValues(alpha: 0.25)),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const ValueKey('settings-backup-reminder'),
                  onTap: () => context.go('/settings/backup-restore'),
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.s12),
                    child: Row(
                      children: [
                        Icon(
                          stale
                              ? Icons.warning_amber_rounded
                              : Icons.verified_user_outlined,
                          color: accent,
                        ),
                        const SizedBox(width: AppTokens.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                BackupStatusController.summaryText(),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: accent,
                                  fontWeight: AppTokens.wMedium,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '数据仅保存在本机，点击可立即备份并分享。',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: accent),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionTitle extends StatelessWidget {
  const _SettingsSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: AppTokens.s4, bottom: AppTokens.s8),
      child: Text(
        title,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: AppTokens.wMedium,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.r8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      children: [
        ListTile(
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(AppTokens.r8),
            ),
            child: Icon(icon, size: 20, color: scheme.primary),
          ),
          title: Text(title, style: theme.textTheme.bodyLarge),
          subtitle: Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          trailing: Icon(
            Icons.chevron_right,
            color: scheme.onSurfaceVariant,
          ),
          onTap: onTap,
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 68,
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
      ],
    );
  }
}
