import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../models/enums.dart';
import '../../theme/semantic_colors.dart';
import '../../theme/tokens.dart';
import '../../widgets/empty_state.dart';
import '../attachments/attachment_providers.dart';
import '../orders/order_form_page.dart';
import '../orders/order_providers.dart';
import '../opportunities/opportunity_providers.dart';
import '../opportunities/supplier_substitution.dart';
import 'contact_actions.dart';
import 'customer_providers.dart';
import 'customer_widgets.dart';

class CustomerDetailPage extends ConsumerWidget {
  const CustomerDetailPage({
    required this.customerId,
    this.highlightedPlanId,
    this.invalidPlanId = false,
    super.key,
  });

  final int? customerId;
  final int? highlightedPlanId;
  final bool invalidPlanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = customerId;
    if (id == null) {
      return _MissingCustomer(message: '客户编号无效');
    }

    final detail = ref.watch(customerDetailProvider(id));
    return DefaultTabController(
      length: 4,
      initialIndex: highlightedPlanId != null || invalidPlanId ? 3 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('客户详情'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '概览'),
              Tab(text: '项目'),
              Tab(text: '业务'),
              Tab(text: '动态'),
            ],
          ),
          actions: [
            IconButton(
              tooltip: '编辑客户',
              onPressed: () => context.push('/customers/$id/edit'),
              icon: const Icon(Icons.edit_outlined),
            ),
            PopupMenuButton<_CustomerAction>(
              tooltip: '更多操作',
              onSelected: (action) {
                if (action == _CustomerAction.delete) {
                  _deleteCustomer(context, ref, id);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _CustomerAction.delete,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_outline),
                    title: Text('删除客户'),
                  ),
                ),
              ],
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/customers/$id/followups/new'),
          icon: const Icon(Icons.add_comment_outlined),
          label: const Text('记录跟进'),
        ),
        body: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => CustomerAsyncError(
            onRetry: () => ref.invalidate(customerDetailProvider(id)),
          ),
          data: (value) {
            if (value == null) return const _MissingCustomerBody();
            final hasHighlightedPlan =
                highlightedPlanId != null &&
                value.plans.any((plan) => plan.id == highlightedPlanId);
            final showPlanWarning =
                invalidPlanId ||
                (highlightedPlanId != null && !hasHighlightedPlan);
            return TabBarView(
              children: [
                _detailList(ref, id, [
                  if (showPlanWarning) ...[
                    const _InlineMessage(
                      icon: Icons.info_outline,
                      message: '指定的跟进计划不存在',
                    ),
                    const SizedBox(height: AppTokens.s16),
                  ],
                  _CustomerOverview(
                    customer: value.customer,
                    tags: value.tags,
                    completedAmountCents: value.completedAmountCents,
                    onCall: () => _call(
                      context,
                      ref,
                      value.customer.phone,
                      customerId: id,
                      contactName: value.customer.name,
                    ),
                    quickActions: _CustomerQuickActions(
                      onAddContact: () => _editContact(context, ref, id),
                      onAddOpportunity: () =>
                          context.push('/customers/$id/opportunities/new'),
                      onAddBusiness: () => _showBusinessActions(
                        context,
                        customerId: id,
                        opportunities: value.opportunities,
                      ),
                      onAddOrder: () =>
                          context.push('/customers/$id/orders/new'),
                    ),
                  ),
                  const SizedBox(height: AppTokens.s24),
                  _SectionHeader(
                    title: '联系人',
                    count: value.contacts.length,
                    actions: [
                      IconButton(
                        tooltip: '从通讯录导入',
                        onPressed: () => _importContact(context, ref, id),
                        icon: const Icon(Icons.contact_page_outlined),
                      ),
                      IconButton(
                        tooltip: '新增联系人',
                        onPressed: () => _editContact(context, ref, id),
                        icon: const Icon(Icons.person_add_outlined),
                      ),
                    ],
                  ),
                  if (value.contacts.isEmpty)
                    const _SectionEmpty(message: '暂无联系人')
                  else
                    ...value.contacts.map(
                      (contact) => _ContactTile(
                        contact: contact,
                        onCall: () => _call(
                          context,
                          ref,
                          contact.phone,
                          customerId: id,
                          contactName: contact.name,
                        ),
                        onWhatsApp:
                            (contact.whatsapp?.trim().isNotEmpty == true ||
                                contact.phone?.trim().isNotEmpty == true)
                            ? () => _openWhatsApp(
                                context,
                                contact.whatsapp?.trim().isNotEmpty == true
                                    ? contact.whatsapp
                                    : contact.phone,
                                customerId: id,
                                contactName: contact.name,
                              )
                            : null,
                        onEmail: contact.email?.trim().isNotEmpty == true
                            ? () => _sendEmail(
                                context,
                                contact.email,
                                customerId: id,
                                contactName: contact.name,
                              )
                            : null,
                        onEdit: () =>
                            _editContact(context, ref, id, contact: contact),
                        onDelete: () => _deleteContact(context, ref, contact),
                      ),
                    ),
                ]),
                _detailList(ref, id, [
                  _SectionHeader(
                    title: '项目',
                    count: value.opportunities.length,
                    actions: [
                      IconButton(
                        tooltip: '新增项目',
                        onPressed: () =>
                            context.push('/customers/$id/opportunities/new'),
                        icon: const Icon(Icons.add_business_outlined),
                      ),
                    ],
                  ),
                  if (value.opportunities.isEmpty)
                    const _SectionEmpty(message: '暂无项目')
                  else
                    ...value.opportunities.map(
                      (opportunity) => _OpportunityTile(
                        customerId: id,
                        opportunity: opportunity,
                        businessRecords:
                            value.businessByOpportunity[opportunity.id] ??
                            const OpportunityBusinessRecords(
                              quotes: [],
                              samples: [],
                              registrations: [],
                              tenders: [],
                            ),
                        showBusinessRecords: false,
                        onEdit: () => context.push(
                          '/customers/$id/opportunities/${opportunity.id}/edit',
                        ),
                        onDelete: () =>
                            _deleteOpportunity(context, ref, id, opportunity),
                      ),
                    ),
                ]),
                _detailList(ref, id, [
                  _SectionHeader(
                    title: '业务记录',
                    count: value.businessByOpportunity.values.fold<int>(
                      0,
                      (total, records) =>
                          total +
                          records.quotes.length +
                          records.samples.length +
                          records.registrations.length +
                          records.tenders.length,
                    ),
                    actions: [
                      IconButton(
                        tooltip: '新增业务',
                        onPressed: () => _showBusinessActions(
                          context,
                          customerId: id,
                          opportunities: value.opportunities,
                        ),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  if (value.opportunities.isEmpty)
                    const _SectionEmpty(message: '请先创建项目再添加业务记录')
                  else
                    ...value.opportunities.map(
                      (opportunity) => _OpportunityTile(
                        customerId: id,
                        opportunity: opportunity,
                        businessRecords:
                            value.businessByOpportunity[opportunity.id] ??
                            const OpportunityBusinessRecords(
                              quotes: [],
                              samples: [],
                              registrations: [],
                              tenders: [],
                            ),
                        showProjectActions: false,
                        onEdit: () => context.push(
                          '/customers/$id/opportunities/${opportunity.id}/edit',
                        ),
                        onDelete: () =>
                            _deleteOpportunity(context, ref, id, opportunity),
                      ),
                    ),
                  const SizedBox(height: AppTokens.s24),
                  _SectionHeader(
                    title: '订单',
                    count: value.orders.length,
                    actions: [
                      IconButton(
                        tooltip: '新增订单',
                        onPressed: () =>
                            context.push('/customers/$id/orders/new'),
                        icon: const Icon(Icons.add_shopping_cart_outlined),
                      ),
                    ],
                  ),
                  if (value.orders.isEmpty)
                    const _SectionEmpty(message: '暂无订单')
                  else
                    ...value.orders.map((order) {
                      final status = OrderStatus.fromDb(order.status);
                      final nextStatus = status.nextStatus;
                      final canCancel =
                          status != OrderStatus.completed &&
                          status != OrderStatus.cancelled;
                      return _OrderTile(
                        order: order,
                        status: status,
                        attachmentRoute: AttachmentOwnerRoute(
                          type: AttachmentOwnerType.order,
                          id: order.id,
                        ),
                        onEdit: () => context.push(
                          '/customers/$id/orders/${order.id}/edit',
                        ),
                        onAdvance: nextStatus == null
                            ? null
                            : () => _transitionOrder(
                                context,
                                ref,
                                id,
                                order,
                                nextStatus,
                              ),
                        onCancel: canCancel
                            ? () => _cancelOrder(context, ref, id, order)
                            : null,
                        onDelete: () => _deleteOrder(context, ref, id, order),
                      );
                    }),
                ]),
                _detailList(ref, id, [
                  if (showPlanWarning) ...[
                    const _InlineMessage(
                      icon: Icons.info_outline,
                      message: '指定的跟进计划不存在',
                    ),
                    const SizedBox(height: AppTokens.s16),
                  ],
                  _SectionHeader(
                    title: '跟进计划',
                    count: value.plans.length,
                    actions: [
                      IconButton(
                        key: const ValueKey('add-manual-plan'),
                        tooltip: '新建任务',
                        onPressed: () =>
                            context.push('/customers/$id/plans/new'),
                        icon: const Icon(Icons.add_alarm_outlined),
                      ),
                    ],
                  ),
                  if (value.plans.isEmpty)
                    const _SectionEmpty(message: '暂无跟进计划')
                  else
                    ...value.plans.map(
                      (plan) => _PlanTile(
                        plan: plan,
                        highlighted:
                            hasHighlightedPlan && plan.id == highlightedPlanId,
                        onAction: (action) =>
                            _handlePlanAction(context, ref, id, plan, action),
                      ),
                    ),
                  const SizedBox(height: AppTokens.s24),
                  _SectionHeader(
                    title: '项目变更',
                    count: value.opportunityChanges.length,
                  ),
                  if (value.opportunityChanges.isEmpty)
                    const _SectionEmpty(message: '暂无项目变更')
                  else
                    ...value.opportunityChanges.map(
                      (change) => _OpportunityChangeTile(
                        change: change,
                        opportunityName: value.opportunities
                            .where((item) => item.id == change.opportunityId)
                            .map((item) => item.name)
                            .firstOrNull,
                      ),
                    ),
                  const SizedBox(height: AppTokens.s24),
                  _SectionHeader(title: '跟进记录', count: value.followups.length),
                  if (value.followups.isEmpty)
                    const _SectionEmpty(message: '暂无跟进记录')
                  else
                    _FollowupTimeline(
                      followups: value.followups,
                      contacts: value.contacts,
                    ),
                ]),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _detailList(WidgetRef ref, int customerId, List<Widget> children) =>
      RefreshIndicator(
        onRefresh: () async {
          ref.read(customerRevisionProvider.notifier).refresh();
          await ref.read(customerDetailProvider(customerId).future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppTokens.s16,
            AppTokens.s8,
            AppTokens.s16,
            AppTokens.s32 + AppTokens.minTouchTarget,
          ),
          children: children,
        ),
      );

  Future<void> _call(
    BuildContext context,
    WidgetRef ref,
    String? phone, {
    int? customerId,
    String? contactName,
  }) async {
    try {
      await ref.read(contactActionsProvider).call(phone ?? '');
      if (context.mounted && customerId != null) {
        _promptFollowupAfterContact(
          context,
          customerId: customerId,
          channel: '拨号',
          contactName: contactName,
        );
      }
    } on ContactActionException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) _showMessage(context, '当前设备无法拨打电话');
    }
  }

  Future<void> _openWhatsApp(
    BuildContext context,
    String? number, {
    required int customerId,
    String? contactName,
  }) async {
    try {
      await launchWhatsApp(number);
      if (context.mounted) {
        _promptFollowupAfterContact(
          context,
          customerId: customerId,
          channel: 'WhatsApp',
          contactName: contactName,
        );
      }
    } on ContactActionException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) _showMessage(context, '当前设备无法打开 WhatsApp');
    }
  }

  Future<void> _sendEmail(
    BuildContext context,
    String? email, {
    required int customerId,
    String? contactName,
  }) async {
    try {
      await launchEmail(email);
      if (context.mounted) {
        _promptFollowupAfterContact(
          context,
          customerId: customerId,
          channel: '邮件',
          contactName: contactName,
        );
      }
    } on ContactActionException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) _showMessage(context, '当前设备无法打开邮件应用');
    }
  }

  void _promptFollowupAfterContact(
    BuildContext context, {
    required int customerId,
    required String channel,
    String? contactName,
  }) {
    final target = contactName == null || contactName.trim().isEmpty
        ? ''
        : '（${contactName.trim()}）';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('已发起$channel联系$target，是否顺手记一条跟进？'),
          action: SnackBarAction(
            label: '记跟进',
            onPressed: () {
              if (context.mounted) {
                context.push('/customers/$customerId/followups/new');
              }
            },
          ),
        ),
      );
  }

  Future<void> _showBusinessActions(
    BuildContext context, {
    required int customerId,
    required List<OpportunityRow> opportunities,
  }) async {
    if (opportunities.isEmpty) {
      final create = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.s24,
              AppTokens.s8,
              AppTokens.s24,
              AppTokens.s24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '先创建项目',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: AppTokens.s8),
                const Text('报价、样品、注册和招标都需要关联到具体项目。'),
                const SizedBox(height: AppTokens.s24),
                FilledButton.icon(
                  key: const ValueKey('business-create-opportunity'),
                  onPressed: () => Navigator.pop(sheetContext, true),
                  icon: const Icon(Icons.add_business_outlined),
                  label: const Text('新增项目'),
                ),
              ],
            ),
          ),
        ),
      );
      if (create == true && context.mounted) {
        await context.push('/customers/$customerId/opportunities/new');
      }
      return;
    }

    var selectedOpportunityId = opportunities.first.id;
    final route = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final base =
              '/customers/$customerId/opportunities/$selectedOpportunityId';
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.s16,
                AppTokens.s4,
                AppTokens.s16,
                AppTokens.s16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('新增业务记录', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: AppTokens.s16),
                  if (opportunities.length == 1)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.work_outline),
                      title: const Text('关联项目'),
                      subtitle: Text(opportunities.single.name),
                    )
                  else
                    DropdownButtonFormField<int>(
                      key: const ValueKey('business-opportunity-selector'),
                      initialValue: selectedOpportunityId,
                      decoration: const InputDecoration(labelText: '关联项目'),
                      items: opportunities
                          .map(
                            (opportunity) => DropdownMenuItem(
                              value: opportunity.id,
                              child: Text(
                                opportunity.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value != null) {
                          setSheetState(() => selectedOpportunityId = value);
                        }
                      },
                    ),
                  const SizedBox(height: AppTokens.s12),
                  _BusinessActionTile(
                    key: const ValueKey('business-action-quote'),
                    icon: Icons.request_quote_outlined,
                    title: '报价',
                    subtitle: '创建新报价版本',
                    onTap: () => Navigator.pop(context, '$base/quotes/new'),
                  ),
                  _BusinessActionTile(
                    key: const ValueKey('business-action-sample'),
                    icon: Icons.inventory_2_outlined,
                    title: '样品',
                    subtitle: '登记寄样与测试进度',
                    onTap: () => Navigator.pop(context, '$base/samples/new'),
                  ),
                  _BusinessActionTile(
                    key: const ValueKey('business-action-registration'),
                    icon: Icons.assignment_outlined,
                    title: '注册',
                    subtitle: '维护资料、提交与结果',
                    onTap: () =>
                        Navigator.pop(context, '$base/registrations/new'),
                  ),
                  _BusinessActionTile(
                    key: const ValueKey('business-action-tender'),
                    icon: Icons.gavel_outlined,
                    title: '招标',
                    subtitle: '维护资格、授权与风险',
                    onTap: () => Navigator.pop(context, '$base/tenders/new'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (route != null && context.mounted) await context.push(route);
  }

  Future<void> _importContact(
    BuildContext context,
    WidgetRef ref,
    int customerId,
  ) async {
    try {
      final imported = await ref.read(contactActionsProvider).pickContact();
      if (imported == null || !context.mounted) return;
      await _editContact(
        context,
        ref,
        customerId,
        initial: ContactDraft(
          name: imported.name,
          position: imported.position,
          phone: imported.phone,
        ),
      );
    } on ContactActionException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, '无法读取通讯录，请在系统设置中允许通讯录权限');
      }
    }
  }

  Future<void> _editContact(
    BuildContext context,
    WidgetRef ref,
    int customerId, {
    ContactRow? contact,
    ContactDraft? initial,
  }) async {
    final location = contact == null
        ? Uri(
            path: '/customers/$customerId/contacts/new',
            queryParameters: {
              if (initial?.name.trim().isNotEmpty == true)
                'name': initial!.name,
              if (initial?.phone?.trim().isNotEmpty == true)
                'phone': initial!.phone,
            },
          ).toString()
        : '/customers/$customerId/contacts/${contact.id}/edit';
    await context.push(location);
  }

  Future<void> _deleteContact(
    BuildContext context,
    WidgetRef ref,
    ContactRow contact,
  ) async {
    final confirmed = await _confirm(
      context,
      title: '删除联系人',
      message: '确定删除联系人“${contact.name}”吗？',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(customerServiceProvider).deleteContact(contact.id);
      ref.read(customerRevisionProvider.notifier).refresh();
    } catch (_) {
      if (context.mounted) _showMessage(context, '删除失败，请重试');
    }
  }

  Future<void> _deleteCustomer(
    BuildContext context,
    WidgetRef ref,
    int customerId,
  ) async {
    final confirmed = await _confirm(
      context,
      title: '删除客户',
      message: '客户资料、联系人、计划和跟进记录将一并删除，此操作无法撤销。',
    );
    if (!confirmed || !context.mounted) return;
    try {
      final report = await ref
          .read(customerServiceProvider)
          .deleteCustomer(customerId);
      ref.read(customerRevisionProvider.notifier).refresh();
      if (report.hasFailures && context.mounted) {
        _showMessage(context, '客户已删除，但附件清理失败，下次启动会自动重试');
      }
      if (context.mounted) context.go('/customers');
    } catch (_) {
      if (context.mounted) _showMessage(context, '删除失败，请重试');
    }
  }

  Future<void> _handlePlanAction(
    BuildContext context,
    WidgetRef ref,
    int customerId,
    FollowPlanRow plan,
    _PlanAction action,
  ) async {
    if (action == _PlanAction.edit) {
      await context.push('/customers/$customerId/plans/${plan.id}/edit');
      return;
    }
    if (action == _PlanAction.cancel) {
      final confirmed = await _confirm(
        context,
        title: '取消任务',
        message: '任务会保留在历史记录中。',
        confirmLabel: '确认取消',
      );
      if (!confirmed || !context.mounted) return;
    }
    try {
      final service = ref.read(customerServiceProvider);
      final warning = switch (action) {
        _PlanAction.complete => await service.completePlan(customerId, plan.id),
        _PlanAction.postpone => await service.postponePlan(customerId, plan.id),
        _PlanAction.cancel => await service.cancelPlan(customerId, plan.id),
        _PlanAction.edit => null,
      };
      ref.read(customerRevisionProvider.notifier).refresh();
      ref.invalidate(homePlansProvider);
      ref.invalidate(customerDetailProvider(customerId));
      if (warning != null && context.mounted) _showMessage(context, warning);
    } on CustomerValidationException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) _showMessage(context, '任务更新失败，请重试');
    }
  }

  Future<void> _transitionOrder(
    BuildContext context,
    WidgetRef ref,
    int customerId,
    OrderRow order,
    OrderStatus target,
  ) async {
    try {
      await ref
          .read(orderServiceProvider)
          .transitionOrder(customerId, order.id, target);
      ref.read(customerRevisionProvider.notifier).refresh();
    } on OrderValidationException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) _showMessage(context, '订单状态更新失败，请重试');
    }
  }

  Future<void> _deleteOpportunity(
    BuildContext context,
    WidgetRef ref,
    int customerId,
    OpportunityRow opportunity,
  ) async {
    final confirmed = await _confirm(
      context,
      title: '删除项目',
      message: '确定删除项目“${opportunity.name}”吗？有关联业务记录的项目不能删除。',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref
          .read(opportunityServiceProvider)
          .deleteOpportunity(customerId, opportunity.id);
      ref.read(customerRevisionProvider.notifier).refresh();
    } on OpportunityValidationException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) _showMessage(context, '删除项目失败，请重试');
    }
  }

  Future<void> _cancelOrder(
    BuildContext context,
    WidgetRef ref,
    int customerId,
    OrderRow order,
  ) async {
    final confirmed = await _confirm(
      context,
      title: '取消订单',
      message: '确定取消订单“${order.orderNo}”吗？',
      confirmLabel: '确认取消',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(orderServiceProvider).cancelOrder(customerId, order.id);
      ref.read(customerRevisionProvider.notifier).refresh();
    } on OrderValidationException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) _showMessage(context, '取消订单失败，请重试');
    }
  }

  Future<void> _deleteOrder(
    BuildContext context,
    WidgetRef ref,
    int customerId,
    OrderRow order,
  ) async {
    final confirmed = await _confirm(
      context,
      title: '删除订单',
      message: '确定删除订单“${order.orderNo}”吗？此操作无法撤销。',
    );
    if (!confirmed || !context.mounted) return;
    try {
      final report = await ref
          .read(orderServiceProvider)
          .deleteOrder(customerId, order.id);
      ref.read(customerRevisionProvider.notifier).refresh();
      if (report.hasFailures && context.mounted) {
        _showMessage(context, '订单已删除，但附件清理失败，下次启动会自动重试');
      }
    } on OrderValidationException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } catch (_) {
      if (context.mounted) _showMessage(context, '删除订单失败，请重试');
    }
  }

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = '删除',
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirmLabel),
            ),
          ],
        ),
      ) ??
      false;

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _CustomerOverview extends StatelessWidget {
  const _CustomerOverview({
    required this.customer,
    required this.tags,
    required this.completedAmountCents,
    required this.onCall,
    required this.quickActions,
  });

  final CustomerRow customer;
  final List<TagRow> tags;
  final int completedAmountCents;
  final VoidCallback onCall;
  final Widget quickActions;

  @override
  Widget build(BuildContext context) {
    final company = customer.company?.trim();
    final phone = customer.phone?.trim();
    final fields = <(IconData, String, String?)>[
      (Icons.badge_outlined, '编号', customer.customerNo),
      (Icons.category_outlined, '类型', customer.customerType),
      (Icons.person_pin_outlined, '负责人', customer.owner),
      (Icons.business_outlined, '公司', company),
      (Icons.phone_outlined, '电话', phone),
      (Icons.chat_outlined, '微信', customer.wechat),
      (Icons.location_on_outlined, '地址', customer.address),
      (Icons.input_outlined, '来源', customer.source),
      (Icons.notes_outlined, '备注', customer.note),
      (Icons.history_edu_outlined, '招标经验', customer.tenderExperience),
      (Icons.verified_outlined, '投标资格', customer.tenderQualification),
      (Icons.account_balance_outlined, '投标主体', customer.tenderBidder),
      (Icons.groups_outlined, '当地团队', customer.localTeamStatus),
      (Icons.payments_outlined, '资金状态', customer.fundingStatus),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomerGradeBadge(grade: CustomerGrade.fromDb(customer.grade)),
            const SizedBox(width: AppTokens.s12),
            Expanded(
              child: Text(
                customer.name,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: AppTokens.f24,
                  fontWeight: AppTokens.wSemibold,
                ),
              ),
            ),
            const SizedBox(width: AppTokens.s8),
            CustomerStageBadge(stage: CustomerStage.fromDb(customer.stage)),
          ],
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: AppTokens.s12),
          Wrap(
            spacing: AppTokens.s8,
            runSpacing: AppTokens.s8,
            children: tags
                .map(
                  (tag) => Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(tag.name),
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: AppTokens.s16),
        quickActions,
        const SizedBox(height: AppTokens.s16),
        const Divider(height: 1),
        _InfoRow(
          icon: Icons.account_balance_wallet_outlined,
          label: '累计成交金额',
          value: formatAmountCents(completedAmountCents),
        ),
        ...fields
            .where((field) => field.$3?.trim().isNotEmpty ?? false)
            .map(
              (field) => _InfoRow(
                icon: field.$1,
                label: field.$2,
                value: field.$3!.trim(),
                trailing: field.$2 == '电话'
                    ? IconButton(
                        tooltip: '拨打电话',
                        onPressed: onCall,
                        icon: const Icon(Icons.call_outlined),
                      )
                    : null,
              ),
            ),
        if (!fields.any((field) => field.$3?.trim().isNotEmpty ?? false))
          const _SectionEmpty(message: '暂无更多资料'),
      ],
    );
  }
}

class _CustomerQuickActions extends StatelessWidget {
  const _CustomerQuickActions({
    required this.onAddContact,
    required this.onAddOpportunity,
    required this.onAddBusiness,
    required this.onAddOrder,
  });

  final VoidCallback onAddContact;
  final VoidCallback onAddOpportunity;
  final VoidCallback onAddBusiness;
  final VoidCallback onAddOrder;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('customer-quick-actions'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('快捷操作', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: AppTokens.s8),
      Row(
        children: [
          Expanded(
            child: _QuickActionButton(
              key: const ValueKey('quick-add-contact'),
              icon: Icons.person_add_outlined,
              label: '联系人',
              onPressed: onAddContact,
            ),
          ),
          const SizedBox(width: AppTokens.s8),
          Expanded(
            child: _QuickActionButton(
              key: const ValueKey('quick-add-opportunity'),
              icon: Icons.add_business_outlined,
              label: '项目',
              onPressed: onAddOpportunity,
            ),
          ),
          const SizedBox(width: AppTokens.s8),
          Expanded(
            child: _QuickActionButton(
              key: const ValueKey('quick-add-business'),
              icon: Icons.post_add_outlined,
              label: '业务',
              onPressed: onAddBusiness,
            ),
          ),
          const SizedBox(width: AppTokens.s8),
          Expanded(
            child: _QuickActionButton(
              key: const ValueKey('quick-add-order'),
              icon: Icons.add_shopping_cart_outlined,
              label: '订单',
              onPressed: onAddOrder,
            ),
          ),
        ],
      ),
    ],
  );
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(68),
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.s4),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon),
        const SizedBox(height: AppTokens.s4),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ],
    ),
  );
}

class _BusinessActionTile extends StatelessWidget {
  const _BusinessActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTokens.s8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppTokens.s4),
          child: Icon(
            icon,
            size: AppTokens.s24,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: AppTokens.s12),
        SizedBox(
          width: AppTokens.minTouchTarget,
          child: Padding(
            padding: const EdgeInsets.only(top: AppTokens.s4),
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
        ),
        Expanded(child: Text(value)),
        ?trailing,
      ],
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    this.actions,
  });

  final String title;
  final int count;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppTokens.minTouchTarget),
    child: Row(
      children: [
        Expanded(
          child: Text(
            '$title  $count',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: AppTokens.f20,
              fontWeight: AppTokens.wSemibold,
            ),
          ),
        ),
        ...?actions,
      ],
    ),
  );
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.contact,
    required this.onCall,
    this.onWhatsApp,
    this.onEmail,
    required this.onEdit,
    required this.onDelete,
  });

  final ContactRow contact;
  final VoidCallback onCall;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onEmail;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final position = contact.position?.trim();
    final phone = contact.phone?.trim();
    final subtitle = [
      if (position != null && position.isNotEmpty) position,
      if (phone != null && phone.isNotEmpty) phone,
      if (contact.email?.trim().isNotEmpty == true) contact.email!.trim(),
      if (contact.whatsapp?.trim().isNotEmpty == true)
        'WhatsApp ${contact.whatsapp!.trim()}',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(child: Icon(Icons.person_outline)),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  contact.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (contact.isDecisionMaker) ...[
                const SizedBox(width: AppTokens.s8),
                const Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text('决策人'),
                ),
              ],
            ],
          ),
          subtitle: subtitle.isEmpty ? null : Text(subtitle),
        ),
        Align(
          key: ValueKey('contact-actions-${contact.id}'),
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: '拨打电话',
                onPressed: onCall,
                icon: const Icon(Icons.call_outlined),
              ),
              if (onWhatsApp != null)
                IconButton(
                  key: ValueKey('contact-whatsapp-${contact.id}'),
                  tooltip: '打开 WhatsApp',
                  onPressed: onWhatsApp,
                  icon: const Icon(Icons.chat_outlined),
                ),
              if (onEmail != null)
                IconButton(
                  key: ValueKey('contact-email-${contact.id}'),
                  tooltip: '发送邮件',
                  onPressed: onEmail,
                  icon: const Icon(Icons.email_outlined),
                ),
              PopupMenuButton<_ContactAction>(
                key: ValueKey('contact-menu-${contact.id}'),
                tooltip: '联系人操作',
                onSelected: (action) {
                  switch (action) {
                    case _ContactAction.edit:
                      onEdit();
                    case _ContactAction.delete:
                      onDelete();
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: _ContactAction.edit, child: Text('编辑')),
                  PopupMenuItem(
                    value: _ContactAction.delete,
                    child: Text('删除'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _OrderAction { edit, advance, cancel, delete }

enum _OpportunityAction { registration, tender, edit, delete }

class _OpportunityTile extends StatelessWidget {
  const _OpportunityTile({
    required this.customerId,
    required this.opportunity,
    required this.businessRecords,
    required this.onEdit,
    required this.onDelete,
    this.showBusinessRecords = true,
    this.showProjectActions = true,
  });

  final OpportunityRow opportunity;
  final OpportunityBusinessRecords businessRecords;
  final int customerId;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool showBusinessRecords;
  final bool showProjectActions;

  String _money(int value) {
    final whole = value ~/ 100;
    final fraction = value.remainder(100).abs().toString().padLeft(2, '0');
    return '${opportunity.currency} $whole.$fraction';
  }

  @override
  Widget build(BuildContext context) {
    final stage = OpportunityStage.fromDb(opportunity.stage);
    final status = OpportunityStatus.fromDb(opportunity.status);
    final recommendation = recommendSupplierSubstitution(
      SupplierSubstitutionInput(
        equipmentBrand: opportunity.equipmentBrand,
        equipmentModel: opportunity.equipmentModel,
        currentSupplier: opportunity.currentSupplier,
        currentPurchaseBrand: opportunity.currentPurchaseBrand,
        supplierStability: opportunity.supplierStability,
        supplierProblem: opportunity.supplierProblem,
        changeWillingness: opportunity.changeWillingness,
        substitutionDifficulty: opportunity.substitutionDifficulty,
        estimatedAnnualVolume: opportunity.estimatedAnnualVolume,
        expectedCloseAt: opportunity.expectedCloseAt == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                opportunity.expectedCloseAt!,
                isUtc: true,
              ),
        stage: stage,
      ),
    );
    final savedEntryPoint = opportunity.entryPoint?.trim();
    final savedInvestmentAdvice = opportunity.investmentAdvice?.trim();
    final hasSavedEntryPoint = savedEntryPoint?.isNotEmpty ?? false;
    final hasSavedInvestmentAdvice = savedInvestmentAdvice?.isNotEmpty ?? false;
    final substitutionDecision = [
      hasSavedEntryPoint ? savedEntryPoint! : recommendation.entryPoint,
      hasSavedInvestmentAdvice
          ? savedInvestmentAdvice!
          : recommendation.investmentAdvice,
    ].join(' · ');
    final substitutionText = hasSavedEntryPoint || hasSavedInvestmentAdvice
        ? substitutionDecision
        : '建议：$substitutionDecision';
    final product = [
      opportunity.productCategory?.trim(),
      opportunity.productModel?.trim(),
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');
    final amount = opportunity.forecastAmountMinor;
    final probability = opportunity.probabilityPercent;
    final weighted = amount == null || probability == null
        ? null
        : amount * probability ~/ 100;
    final nextAction = opportunity.nextAction?.trim();
    final businessCount =
        businessRecords.quotes.length +
        businessRecords.samples.length +
        businessRecords.registrations.length +
        businessRecords.tenders.length;
    return Column(
      key: ValueKey('opportunity-${opportunity.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(child: Icon(Icons.work_outline)),
          title: Text(
            opportunity.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (product.isNotEmpty)
                Text(product, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('${stage.label} · ${status.label}'),
              Text(
                substitutionText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (amount != null)
                Text(
                  weighted == null
                      ? '预计 ${_money(amount)}'
                      : '预计 ${_money(amount)} · 加权 ${_money(weighted)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              if (nextAction != null && nextAction.isNotEmpty)
                Text(
                  '下一步：$nextAction',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        if (showProjectActions)
          Align(
            key: ValueKey('opportunity-actions-${opportunity.id}'),
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: '新增报价',
                  onPressed: () => context.push(
                    '/customers/$customerId/opportunities/${opportunity.id}/quotes/new',
                  ),
                  icon: const Icon(Icons.request_quote_outlined),
                ),
                IconButton(
                  tooltip: '新增样品',
                  onPressed: () => context.push(
                    '/customers/$customerId/opportunities/${opportunity.id}/samples/new',
                  ),
                  icon: const Icon(Icons.inventory_2_outlined),
                ),
                PopupMenuButton<_OpportunityAction>(
                  key: ValueKey('opportunity-menu-${opportunity.id}'),
                  tooltip: '项目操作',
                  onSelected: (action) {
                    switch (action) {
                      case _OpportunityAction.registration:
                        context.push(
                          '/customers/$customerId/opportunities/${opportunity.id}/registrations/new',
                        );
                      case _OpportunityAction.tender:
                        context.push(
                          '/customers/$customerId/opportunities/${opportunity.id}/tenders/new',
                        );
                      case _OpportunityAction.edit:
                        onEdit();
                      case _OpportunityAction.delete:
                        onDelete();
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: _OpportunityAction.registration,
                      child: Text('新增注册'),
                    ),
                    PopupMenuItem(
                      value: _OpportunityAction.tender,
                      child: Text('新增招标'),
                    ),
                    PopupMenuItem(
                      value: _OpportunityAction.edit,
                      child: Text('编辑'),
                    ),
                    PopupMenuItem(
                      value: _OpportunityAction.delete,
                      child: Text('删除'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (showBusinessRecords && businessCount > 0)
          Padding(
            padding: const EdgeInsets.only(left: AppTokens.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '业务记录（$businessCount）',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                ...businessRecords.quotes.map(
                  (quote) => _BusinessRecordTile(
                    title: '报价 ${quote.quoteNo} · v${quote.version}',
                    subtitle: formatDateTime(localDateTime(quote.quotedAt)),
                    icon: Icons.request_quote_outlined,
                    onTap: () => context.push(
                      '/customers/$customerId/opportunities/${opportunity.id}/quotes/${quote.id}',
                    ),
                    attachmentRoute: AttachmentOwnerRoute(
                      type: AttachmentOwnerType.quote,
                      id: quote.id,
                    ),
                  ),
                ),
                ...businessRecords.samples.map(
                  (sample) => _BusinessRecordTile(
                    title: '样品 ${_recordLabel(sample.sampleModel)}',
                    subtitle: SampleStatus.fromDb(sample.status).label,
                    icon: Icons.inventory_2_outlined,
                    onTap: () => context.push(
                      '/customers/$customerId/opportunities/${opportunity.id}/samples/${sample.id}/edit',
                    ),
                    attachmentRoute: AttachmentOwnerRoute(
                      type: AttachmentOwnerType.sample,
                      id: sample.id,
                    ),
                  ),
                ),
                ...businessRecords.registrations.map(
                  (registration) => _BusinessRecordTile(
                    title: '注册 ${_recordLabel(registration.country)}',
                    subtitle: RegistrationStatus.fromDb(
                      registration.status,
                    ).label,
                    icon: Icons.assignment_outlined,
                    onTap: () => context.push(
                      '/customers/$customerId/opportunities/${opportunity.id}/registrations/${registration.id}/edit',
                    ),
                    attachmentRoute: AttachmentOwnerRoute(
                      type: AttachmentOwnerType.registration,
                      id: registration.id,
                    ),
                  ),
                ),
                ...businessRecords.tenders.map(
                  (tender) => _BusinessRecordTile(
                    title:
                        '招标 ${_recordLabel(tender.projectNo, fallback: tender.name)}',
                    subtitle: TenderStatus.fromDb(tender.status).label,
                    icon: Icons.gavel_outlined,
                    onTap: () => context.push(
                      '/customers/$customerId/opportunities/${opportunity.id}/tenders/${tender.id}/edit',
                    ),
                    attachmentRoute: AttachmentOwnerRoute(
                      type: AttachmentOwnerType.tender,
                      id: tender.id,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BusinessRecordTile extends StatelessWidget {
  const _BusinessRecordTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    required this.attachmentRoute,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final AttachmentOwnerRoute attachmentRoute;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
    trailing: _AttachmentAction(route: attachmentRoute),
    onTap: onTap,
  );
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({
    required this.order,
    required this.status,
    required this.attachmentRoute,
    required this.onEdit,
    required this.onAdvance,
    required this.onCancel,
    required this.onDelete,
  });

  final OrderRow order;
  final OrderStatus status;
  final AttachmentOwnerRoute attachmentRoute;
  final VoidCallback onEdit;
  final VoidCallback? onAdvance;
  final VoidCallback? onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final description = order.description?.trim();
    return Column(
      key: ValueKey('order-${order.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(child: Icon(Icons.receipt_long_outlined)),
          title: Text(
            order.orderNo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${formatDateTime(localDateTime(order.orderedAt))} · '
                '${formatAmountCents(order.amountCents)} · ${status.label}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (description != null && description.isNotEmpty)
                Text(description, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        Align(
          key: ValueKey('order-actions-${order.id}'),
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _AttachmentAction(route: attachmentRoute),
              PopupMenuButton<_OrderAction>(
                key: ValueKey('order-menu-${order.id}'),
                tooltip: '订单操作',
                onSelected: (action) {
                  switch (action) {
                    case _OrderAction.edit:
                      onEdit();
                    case _OrderAction.advance:
                      onAdvance?.call();
                    case _OrderAction.cancel:
                      onCancel?.call();
                    case _OrderAction.delete:
                      onDelete();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: _OrderAction.edit,
                    child: Text('编辑'),
                  ),
                  if (onAdvance != null)
                    PopupMenuItem(
                      value: _OrderAction.advance,
                      child: Text('推进至${status.nextStatus!.label}'),
                    ),
                  if (onCancel != null)
                    const PopupMenuItem(
                      value: _OrderAction.cancel,
                      child: Text('取消订单'),
                    ),
                  const PopupMenuItem(
                    value: _OrderAction.delete,
                    child: Text('删除'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.plan,
    required this.highlighted,
    required this.onAction,
  });

  final FollowPlanRow plan;
  final bool highlighted;
  final ValueChanged<_PlanAction> onAction;

  @override
  Widget build(BuildContext context) {
    final status = PlanStatus.fromDb(plan.status);
    final semantic = AppSemanticColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final color = switch (status) {
      PlanStatus.completed => semantic.done,
      PlanStatus.overdue => semantic.overdue,
      PlanStatus.notified => semantic.today,
      PlanStatus.pending => semantic.upcoming,
      PlanStatus.cancelled => scheme.outline,
    };
    return Container(
      key: ValueKey('plan-${plan.id}'),
      margin: const EdgeInsets.only(bottom: AppTokens.s8),
      padding: const EdgeInsets.all(AppTokens.s12),
      decoration: BoxDecoration(
        color: highlighted ? scheme.primaryContainer : scheme.surface,
        border: Border.all(
          color: highlighted ? scheme.primary : scheme.outlineVariant,
          width: highlighted ? AppTokens.timelineLineWidth : 1,
        ),
        borderRadius: BorderRadius.circular(AppTokens.r8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.event_outlined, color: color),
          const SizedBox(width: AppTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: AppTokens.wMedium,
                  ),
                ),
                const SizedBox(height: AppTokens.s4),
                Text(
                  planTimingLabel(localDateTime(plan.planAt)),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: color),
                ),
                const SizedBox(height: AppTokens.s4),
                Text(
                  status.label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: AppTokens.wMedium,
                  ),
                ),
              ],
            ),
          ),
          if (status.isOpen)
            PopupMenuButton<_PlanAction>(
              key: ValueKey('plan-actions-${plan.id}'),
              tooltip: '任务操作',
              onSelected: onAction,
              itemBuilder: (context) => [
                if (TaskSourceType.fromDb(plan.sourceType) ==
                    TaskSourceType.manual)
                  const PopupMenuItem(
                    value: _PlanAction.edit,
                    child: Text('编辑'),
                  ),
                const PopupMenuItem(
                  value: _PlanAction.postpone,
                  child: Text('延期一天'),
                ),
                const PopupMenuItem(
                  value: _PlanAction.complete,
                  child: Text('标记完成'),
                ),
                const PopupMenuItem(
                  value: _PlanAction.cancel,
                  child: Text('取消任务'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

enum _PlanAction { edit, postpone, complete, cancel }

class _OpportunityChangeTile extends StatelessWidget {
  const _OpportunityChangeTile({
    required this.change,
    required this.opportunityName,
  });

  final OpportunityChangeRow change;
  final String? opportunityName;

  @override
  Widget build(BuildContext context) {
    final label = _opportunityChangeLabel(change.fieldKey);
    final oldValue = _opportunityChangeValue(change.fieldKey, change.oldValue);
    final newValue = _opportunityChangeValue(change.fieldKey, change.newValue);
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.manage_history_outlined, color: scheme.primary),
      title: Text(label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$oldValue → $newValue',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '${opportunityName ?? '已删除项目'} · '
            '${formatDateTime(localDateTime(change.changedAt))}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

String _opportunityChangeLabel(String key) => switch (key) {
  'name' => '项目名称',
  'owner' => '负责人',
  'stage' => '销售阶段',
  'status' => '投入状态',
  'forecastAmountMinor' => '预计金额',
  'currency' => '币种',
  'probabilityPercent' => '成交概率',
  'expectedCloseAt' => '预计成交日期',
  'currentObstacle' => '当前障碍',
  'nextAction' => '下一步行动',
  'nextFollowAt' => '下次跟进日期',
  _ => key,
};

String _opportunityChangeValue(String key, String? raw) {
  if (raw == null || raw.trim().isEmpty) return '未填写';
  return switch (key) {
    'stage' => OpportunityStage.fromDb(raw).label,
    'status' => OpportunityStatus.fromDb(raw).label,
    'forecastAmountMinor' => _minorAmountText(int.tryParse(raw)),
    'probabilityPercent' => '$raw%',
    'expectedCloseAt' || 'nextFollowAt' => _changeDateText(raw),
    _ => raw,
  };
}

String _minorAmountText(int? value) {
  if (value == null) return '未填写';
  final sign = value < 0 ? '-' : '';
  final absolute = value.abs();
  return '$sign${absolute ~/ 100}.${(absolute % 100).toString().padLeft(2, '0')}';
}

String _changeDateText(String raw) {
  final value = int.tryParse(raw);
  return value == null ? raw : formatDateTime(localDateTime(value));
}

class _FollowupTimeline extends StatelessWidget {
  const _FollowupTimeline({required this.followups, required this.contacts});

  final List<FollowupRow> followups;
  final List<ContactRow> contacts;

  @override
  Widget build(BuildContext context) {
    final ordered = [...followups]
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    final contactNames = {
      for (final contact in contacts) contact.id: contact.name,
    };
    return Column(
      children: [
        for (var index = 0; index < ordered.length; index++)
          _TimelineEntry(
            followup: ordered[index],
            contactName: _followupContactName(ordered[index], contactNames),
            isLast: index == ordered.length - 1,
          ),
      ],
    );
  }
}

String? _followupContactName(
  FollowupRow followup,
  Map<int, String> contactNames,
) {
  final snapshot = followup.contactNameSnapshot?.trim();
  if (snapshot != null && snapshot.isNotEmpty) return snapshot;
  return contactNames[followup.contactId];
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({
    required this.followup,
    required this.contactName,
    required this.isLast,
  });

  final FollowupRow followup;
  final String? contactName;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final feedback = followup.feedback?.trim();
    final stage = followup.stage == null
        ? null
        : OpportunityStage.fromDb(followup.stage!).label;
    final nextAction = followup.nextAction?.trim();
    final pauseReason = followup.pauseReason?.trim();
    final conclusion = followup.conclusion?.trim();
    final attitude = followup.attitude == null
        ? null
        : CustomerAttitude.fromDb(followup.attitude!).label;
    final owner = followup.owner?.trim();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: AppTokens.s24,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                if (!isLast)
                  Positioned(
                    top: AppTokens.timelineDotSize,
                    bottom: 0,
                    child: SizedBox(
                      width: AppTokens.timelineLineWidth,
                      child: ColoredBox(color: scheme.outlineVariant),
                    ),
                  ),
                Positioned(
                  top: AppTokens.s8,
                  child: SizedBox.square(
                    dimension: AppTokens.timelineDotSize,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.s8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          FollowMethod.fromDb(followup.method).label,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: AppTokens.wMedium),
                        ),
                      ),
                      Text(
                        formatDateTime(localDateTime(followup.occurredAt)),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      _AttachmentAction(
                        route: AttachmentOwnerRoute(
                          type: AttachmentOwnerType.followup,
                          id: followup.id,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.s8),
                  if (contactName != null ||
                      attitude != null ||
                      owner != null) ...[
                    Text(
                      [
                        if (contactName != null) '联系人：$contactName',
                        if (attitude != null) '态度：$attitude',
                        if (owner != null && owner.isNotEmpty) '负责人：$owner',
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppTokens.s8),
                  ],
                  if (feedback != null && feedback.isNotEmpty) ...[
                    Text('客户反馈：$feedback'),
                    if (stage != null) ...[
                      const SizedBox(height: AppTokens.s4),
                      Text('项目阶段：$stage'),
                    ],
                    if (nextAction != null && nextAction.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.s4),
                      Text('下一步行动：$nextAction'),
                    ],
                    if (pauseReason != null && pauseReason.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.s4),
                      Text('暂不跟进：$pauseReason'),
                    ] else if (followup.nextFollowAt != null) ...[
                      const SizedBox(height: AppTokens.s4),
                      Text(
                        '下次跟进：${formatDateTime(localDateTime(followup.nextFollowAt!))}',
                      ),
                    ],
                  ] else ...[
                    Text(followup.content),
                  ],
                  if ((feedback == null || feedback.isEmpty) &&
                      conclusion != null &&
                      conclusion.isNotEmpty) ...[
                    const SizedBox(height: AppTokens.s8),
                    Text(
                      '结论：$conclusion',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentAction extends ConsumerWidget {
  const _AttachmentAction({required this.route});

  final AttachmentOwnerRoute route;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(attachmentCountProvider(route)).value;
    return SizedBox.square(
      key: ValueKey('attachment-${route.segment}-${route.id}'),
      dimension: AppTokens.minTouchTarget,
      child: Badge(
        label: Text('${count ?? 0}'),
        child: IconButton(
          tooltip: '附件（${count ?? 0}）',
          onPressed: () => context.push(route.location),
          icon: const Icon(Icons.attach_file),
        ),
      ),
    );
  }
}

String _recordLabel(String? primary, {String? fallback}) {
  final value = primary?.trim();
  if (value != null && value.isNotEmpty) return value;
  final alternate = fallback?.trim();
  if (alternate != null && alternate.isNotEmpty) return alternate;
  return '未命名';
}

class _SectionEmpty extends StatelessWidget {
  const _SectionEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTokens.s16),
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTokens.s12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppTokens.r8),
    ),
    child: Row(
      children: [
        Icon(icon),
        const SizedBox(width: AppTokens.s12),
        Expanded(child: Text(message)),
      ],
    ),
  );
}

class _MissingCustomer extends StatelessWidget {
  const _MissingCustomer({this.message = '客户不存在'});

  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('客户详情')),
    body: _MissingCustomerBody(message: message),
  );
}

class _MissingCustomerBody extends StatelessWidget {
  const _MissingCustomerBody({this.message = '客户不存在'});

  final String message;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.person_off_outlined,
    message: message,
    actionLabel: '返回客户列表',
    onAction: () => context.go('/customers'),
  );
}

enum _CustomerAction { delete }

enum _ContactAction { edit, delete }
