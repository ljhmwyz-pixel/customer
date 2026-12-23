import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/daos/customer_dao.dart';
import '../../data/database_provider.dart';
import '../../models/enums.dart';
import '../../theme/semantic_colors.dart';
import '../../theme/tokens.dart';
import '../customers/customer_providers.dart';
import '../customers/customer_widgets.dart';

class FunnelPage extends ConsumerWidget {
  const FunnelPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('漏斗与看板')),
      body: dashboard.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => CustomerAsyncError(
          onRetry: () => ref.invalidate(dashboardProvider),
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () => ref.refresh(dashboardProvider.future),
          child: _DashboardBody(data: data),
        ),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.data});
  final DashboardData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = data.metrics;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppTokens.s16,
        AppTokens.s8,
        AppTokens.s16,
        AppTokens.s24,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                metricKey: 'dashboard-metric-客户总数',
                label: '客户总数',
                value: '${m.totalCustomers}',
                icon: Icons.people_outline,
                accentColor: scheme.primary,
                onTap: () => context.go('/customers'),
              ),
            ),
            const SizedBox(width: AppTokens.s8),
            Expanded(
              child: _KpiCard(
                metricKey: 'dashboard-metric-本周跟进',
                label: '本周跟进',
                value: '${m.followupsThisWeek}',
                icon: Icons.forum_outlined,
                accentColor: semantic.done,
                onTap: () => context.go('/customers'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.s8),
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                metricKey: 'dashboard-metric-报价停滞',
                label: '报价停滞',
                value: '${m.stalledQuoteCount}',
                icon: Icons.request_quote_outlined,
                accentColor: m.stalledQuoteCount > 0
                    ? semantic.overdue
                    : scheme.onSurfaceVariant,
                onTap: () => context.go('/customers?anomaly=stalledQuote'),
              ),
            ),
            const SizedBox(width: AppTokens.s8),
            Expanded(
              child: _KpiCard(
                metricKey: 'dashboard-metric-样品停滞',
                label: '样品停滞',
                value: '${m.stalledSampleCount}',
                icon: Icons.science_outlined,
                accentColor: m.stalledSampleCount > 0
                    ? semantic.today
                    : scheme.onSurfaceVariant,
                onTap: () => context.go('/customers?anomaly=stalledSample'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.s16),
        _GradeDistributionCard(counts: m.customerCountsByGrade),
        const SizedBox(height: AppTokens.s16),
        _heading(context, '项目推进漏斗'),
        _StageFunnelCard(counts: m.projectCountsByStage),
        const SizedBox(height: AppTokens.s16),
        _heading(context, '金额与预测'),
        _MetricSurface(
          children: [
            _metric(
              context,
              '未来三个月预计成交',
              _formatCurrencyMap(m.forecastByCurrency),
              Icons.trending_up,
              onTap: () => _openAmountDetails(
                context,
                ref,
                DashboardAmountType.forecast,
                '未来三个月预计成交明细',
              ),
            ),
            _metric(
              context,
              '未来三个月加权预计',
              _formatCurrencyMap(m.weightedForecastByCurrency),
              Icons.insights_outlined,
              onTap: () => _openAmountDetails(
                context,
                ref,
                DashboardAmountType.weighted,
                '未来三个月加权预计明细',
              ),
            ),
            _metric(
              context,
              '已成交金额',
              _formatCurrencyMap(m.wonByCurrency),
              Icons.check_circle_outline,
              showDivider: false,
              onTap: () => _openAmountDetails(
                context,
                ref,
                DashboardAmountType.won,
                '已成交订单明细',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.s16),
        Row(
          children: [
            Expanded(child: _heading(context, '异常入口')),
            if (data.anomalies.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.s8),
                child: Text(
                  '共 ${data.anomalies.length} 项',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: semantic.overdue,
                    fontWeight: AppTokens.wMedium,
                  ),
                ),
              ),
          ],
        ),
        if (data.anomalies.isEmpty)
          const _UnavailableRow(label: '当前没有需要处理的业务异常')
        else
          for (final anomaly in data.anomalies) _AnomalyRow(anomaly: anomaly),
      ],
    );
  }

  void _openAmountDetails(
    BuildContext context,
    WidgetRef ref,
    DashboardAmountType type,
    String title,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AmountDetailsSheet(type: type, title: title),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppTokens.s8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _metric(
    BuildContext context,
    String label,
    String value,
    IconData icon, {
    VoidCallback? onTap,
    bool showDivider = true,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        InkWell(
          key: ValueKey('dashboard-metric-$label'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTokens.s12),
            child: Row(
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: AppTokens.s12),
                Expanded(child: Text(label)),
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: AppTokens.wSemibold,
                    ),
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: AppTokens.s4),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.metricKey,
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final String metricKey;
  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.r8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey(metricKey),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppTokens.r4),
                    ),
                    child: Icon(icon, size: 16, color: accentColor),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: accentColor,
                ),
              ),
              const SizedBox(height: AppTokens.s4),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GradeDistributionCard extends StatelessWidget {
  const _GradeDistributionCard({required this.counts});

  final Map<CustomerGrade, int> counts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.r8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('dashboard-metric-客户等级'),
        onTap: () => context.go('/customers'),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.grade_outlined, size: 18, color: scheme.primary),
                  const SizedBox(width: AppTokens.s8),
                  Text('客户等级', style: theme.textTheme.titleMedium),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              Row(
                children: [
                  for (final grade in CustomerGrade.values)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: grade == CustomerGrade.d ? 0 : AppTokens.s8,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppTokens.s8,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(AppTokens.r4),
                          ),
                          child: Column(
                            children: [
                              Text(
                                grade.label,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: AppTokens.wMedium,
                                ),
                              ),
                              const SizedBox(height: AppTokens.s4),
                              Text(
                                '${counts[grade] ?? 0}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: AppTokens.wSemibold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StageFunnelCard extends StatelessWidget {
  const _StageFunnelCard({required this.counts});

  final Map<OpportunityStage, int> counts;

  static const _orderedStages = <OpportunityStage>[
    OpportunityStage.newLead,
    OpportunityStage.contactEstablished,
    OpportunityStage.needsConfirmed,
    OpportunityStage.quoted,
    OpportunityStage.priceNegotiation,
    OpportunityStage.samplePreparing,
    OpportunityStage.sampleTesting,
    OpportunityStage.registrationInProgress,
    OpportunityStage.tenderPreparing,
    OpportunityStage.awaitingOrder,
    OpportunityStage.won,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final activeStages = [
      for (final stage in _orderedStages)
        if ((counts[stage] ?? 0) > 0) (stage: stage, count: counts[stage]!),
    ];
    final maxCount = activeStages.fold<int>(
      0,
      (prev, e) => e.count > prev ? e.count : prev,
    );
    final total = activeStages.fold<int>(0, (sum, e) => sum + e.count);

    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.r8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.s12),
        child: activeStages.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: AppTokens.s8),
                child: Text(
                  '暂无推进中的项目，添加客户项目后将在此展示漏斗分布',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            : Column(
                children: [
                  for (var i = 0; i < activeStages.length; i++) ...[
                    _StageBarRow(
                      stage: activeStages[i].stage,
                      count: activeStages[i].count,
                      total: total,
                      ratio: maxCount == 0
                          ? 0
                          : activeStages[i].count / maxCount,
                    ),
                    if (i < activeStages.length - 1)
                      const SizedBox(height: AppTokens.s8),
                  ],
                ],
              ),
      ),
    );
  }
}

class _StageBarRow extends StatelessWidget {
  const _StageBarRow({
    required this.stage,
    required this.count,
    required this.total,
    required this.ratio,
  });

  final OpportunityStage stage;
  final int count;
  final int total;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final barColor = stage == OpportunityStage.won
        ? semantic.done
        : scheme.primary;
    final percent = total == 0 ? 0 : (count * 100 / total).round();

    return InkWell(
      key: ValueKey('funnel-stage-${stage.dbValue}'),
      borderRadius: BorderRadius.circular(AppTokens.r4),
      onTap: () => context.go('/customers?opportunityStage=${stage.dbValue}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTokens.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(stage.label, style: theme.textTheme.bodyMedium),
                ),
                Text(
                  '$count 个 · $percent%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: AppTokens.wMedium,
                  ),
                ),
                const SizedBox(width: AppTokens.s4),
                Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s4),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.r4),
              child: LinearProgressIndicator(
                value: ratio.clamp(0.06, 1.0),
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountDetailsSheet extends ConsumerWidget {
  const _AmountDetailsSheet({required this.type, required this.title});

  final DashboardAmountType type;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final db = ref.watch(databaseProvider);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) => FutureBuilder<DashboardAmountDetails>(
        future: db.customerDao.dashboardAmountDetails(
          type: type,
          now: DateTime.now(),
        ),
        builder: (context, snapshot) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.s16,
                  AppTokens.s16,
                  AppTokens.s8,
                  AppTokens.s8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(title, style: theme.textTheme.titleLarge),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      tooltip: '关闭',
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: switch (snapshot.connectionState) {
                  ConnectionState.waiting => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  _ when snapshot.hasError => Center(
                    child: Text(
                      '加载明细失败',
                      style: TextStyle(color: scheme.error),
                    ),
                  ),
                  _ when (snapshot.data?.items.isEmpty ?? true) => Center(
                    child: Text(
                      '暂无相关明细数据',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  _ => ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.all(AppTokens.s16),
                    itemCount: snapshot.data!.items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = snapshot.data!.items[index];
                      final displayMinor = type == DashboardAmountType.weighted
                          ? item.weightedAmountMinor
                          : item.amountMinor;
                      final subtitleParts = <String>[
                        if (item.opportunityName != null) item.opportunityName!,
                        if (item.orderNo != null) '订单 ${item.orderNo}',
                        if (item.probabilityPercent != null)
                          '概率 ${item.probabilityPercent}%',
                      ];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item.customerName),
                        subtitle: subtitleParts.isEmpty
                            ? null
                            : Text(
                                subtitleParts.join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: Text(
                          _formatMinor(item.currency, displayMinor),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: AppTokens.wSemibold,
                            color: scheme.primary,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          context.go('/customers/${item.customerId}');
                        },
                      );
                    },
                  ),
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MetricSurface extends StatelessWidget {
  const _MetricSurface({required this.children});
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.s12),
        child: Column(children: children),
      ),
    );
  }
}

class _AnomalyRow extends StatelessWidget {
  const _AnomalyRow({required this.anomaly});
  final DashboardAnomaly anomaly;

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final (label, icon) = switch (anomaly.kind) {
      DashboardAnomalyKind.stalledQuote => (
        '报价停滞',
        Icons.request_quote_outlined,
      ),
      DashboardAnomalyKind.quoteExpiring => (
        '报价即将到期',
        Icons.event_busy_outlined,
      ),
      DashboardAnomalyKind.stalledSample => ('样品停滞', Icons.science_outlined),
      DashboardAnomalyKind.longSilence => ('长期沉默', Icons.hourglass_empty),
      DashboardAnomalyKind.internalSupport => ('需要内部支持', Icons.support_agent),
      DashboardAnomalyKind.registrationDue => (
        '注册节点到期',
        Icons.assignment_late_outlined,
      ),
      DashboardAnomalyKind.tenderImminent => ('招标临近截止', Icons.gavel_outlined),
      DashboardAnomalyKind.repurchaseDue => ('近期复购', Icons.autorenew),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.s8),
      child: Material(
        color: semantic.overdue.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.r8),
          side: BorderSide(color: semantic.overdue.withValues(alpha: 0.22)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey(
            'dashboard-anomaly-${anomaly.customerId}-${anomaly.kind.name}',
          ),
          onTap: () => context.go('/customers/${anomaly.customerId}'),
          child: ListTile(
            leading: Icon(icon, color: semantic.overdue),
            title: Text(
              '$label · ${anomaly.customerName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              anomaly.detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
      ),
    );
  }
}

class _UnavailableRow extends StatelessWidget {
  const _UnavailableRow({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.r8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: ListTile(
        leading: Icon(Icons.check_circle_outline, color: scheme.primary),
        title: Text(label),
      ),
    );
  }
}

String _formatCurrencyMap(Map<String, int> values) {
  if (values.isEmpty) return '暂无';
  return values.entries
      .map((entry) => _formatMinor(entry.key, entry.value))
      .join('\n');
}

String _formatMinor(String currency, int amount) {
  const zeroDecimalCurrencies = {'JPY', 'KRW', 'VND'};
  final sign = amount < 0 ? '-' : '';
  final absolute = amount.abs();
  if (zeroDecimalCurrencies.contains(currency)) {
    return '$currency $sign${_withThousands(absolute)}';
  }
  final whole = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  return '$currency $sign${_withThousands(whole)}.$fraction';
}

String _withThousands(int value) {
  final raw = '$value';
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final remaining = raw.length - i;
    if (i > 0 && remaining % 3 == 0) buffer.write(',');
    buffer.write(raw[i]);
  }
  return buffer.toString();
}
