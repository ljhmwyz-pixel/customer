import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/enums.dart';
import '../../services/contact_text_parser.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_dropdown_form_field.dart';
import '../../widgets/unsaved_changes_guard.dart';
import 'customer_providers.dart';

class CustomerFormPage extends ConsumerStatefulWidget {
  const CustomerFormPage({this.customerId, super.key});

  final int? customerId;

  @override
  ConsumerState<CustomerFormPage> createState() => _CustomerFormPageState();
}

class _CustomerFormPageState extends ConsumerState<CustomerFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  final _customerNoController = TextEditingController();
  final _customerTypeController = TextEditingController();
  final _ownerController = TextEditingController(text: '本人');
  final _phoneController = TextEditingController();
  final _wechatController = TextEditingController();
  final _addressController = TextEditingController();
  final _sourceController = TextEditingController();
  final _noteController = TextEditingController();
  final _tagsController = TextEditingController();
  final _tenderExperienceController = TextEditingController();
  final _tenderQualificationController = TextEditingController();
  final _tenderBidderController = TextEditingController();
  final _localTeamStatusController = TextEditingController();
  final _fundingStatusController = TextEditingController();

  CustomerStage _stage = CustomerStage.potential;
  CustomerGrade _grade = CustomerGrade.c;
  bool _showMore = false;
  bool _loading = false;
  bool _saving = false;
  bool _trackingChanges = false;
  bool _allowLeave = false;
  Object? _baseline;
  String? _loadError;

  bool get _isEditing => widget.customerId != null;

  List<TextEditingController> get _controllers => [
    _nameController,
    _companyController,
    _customerNoController,
    _customerTypeController,
    _ownerController,
    _phoneController,
    _wechatController,
    _addressController,
    _sourceController,
    _noteController,
    _tagsController,
    _tenderExperienceController,
    _tenderQualificationController,
    _tenderBidderController,
    _localTeamStatusController,
    _fundingStatusController,
  ];

  Object get _currentValue => (
    name: _nameController.text,
    company: _companyController.text,
    customerNo: _customerNoController.text,
    customerType: _customerTypeController.text,
    owner: _ownerController.text,
    phone: _phoneController.text,
    wechat: _wechatController.text,
    address: _addressController.text,
    source: _sourceController.text,
    note: _noteController.text,
    tags: _tagsController.text,
    tenderExperience: _tenderExperienceController.text,
    tenderQualification: _tenderQualificationController.text,
    tenderBidder: _tenderBidderController.text,
    localTeamStatus: _localTeamStatusController.text,
    fundingStatus: _fundingStatusController.text,
    stage: _stage,
    grade: _grade,
  );

  bool get _hasUnsavedChanges =>
      _trackingChanges && !_allowLeave && _baseline != _currentValue;

  @override
  void initState() {
    super.initState();
    for (final controller in _controllers) {
      controller.addListener(_formValueChanged);
    }
    if (_isEditing) {
      _loadCustomer();
    } else {
      _baseline = _currentValue;
      _trackingChanges = true;
    }
  }

  void _formValueChanged() {
    if (_trackingChanges && mounted) setState(() {});
  }

  Future<void> _openPasteDialog() async {
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('粘贴名片或邮件签名'),
        content: TextField(
          key: const ValueKey('customer-paste-input'),
          controller: controller,
          maxLines: 6,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '粘贴包含姓名、公司、电话、邮箱或地址的文本，离线自动提取',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('识别并填充'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (raw == null || raw.trim().isEmpty || !mounted) return;

    final parsed = ContactTextParser.parse(raw);
    if (parsed.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('未识别到可用信息，请检查文本内容')));
      return;
    }

    setState(() {
      if (parsed.name != null && _nameController.text.trim().isEmpty) {
        _nameController.text = parsed.name!;
      }
      if (parsed.company != null && _companyController.text.trim().isEmpty) {
        _companyController.text = parsed.company!;
      }
      if (parsed.phone != null && _phoneController.text.trim().isEmpty) {
        _phoneController.text = parsed.phone!;
      }
      if (parsed.wechat != null && _wechatController.text.trim().isEmpty) {
        _wechatController.text = parsed.wechat!;
      }
      if (parsed.address != null && _addressController.text.trim().isEmpty) {
        _addressController.text = parsed.address!;
      }
      if (parsed.email != null && !_noteController.text.contains(parsed.email!)) {
        final existing = _noteController.text.trim();
        _noteController.text = existing.isEmpty
            ? '邮箱：${parsed.email}'
            : '$existing\n邮箱：${parsed.email}';
      }
      _showMore = true;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('已自动填充识别到的字段，请核对后保存')));
  }

  Future<void> _loadCustomer() async {
    setState(() => _loading = true);
    try {
      final detail = await ref.read(
        customerDetailProvider(widget.customerId!).future,
      );
      if (!mounted) return;
      if (detail == null) {
        setState(() {
          _loading = false;
          _loadError = '客户不存在';
        });
        return;
      }
      final customer = detail.customer;
      _nameController.text = customer.name;
      _companyController.text = customer.company ?? '';
      _customerNoController.text = customer.customerNo ?? '';
      _customerTypeController.text = customer.customerType ?? '';
      _ownerController.text = customer.owner;
      _phoneController.text = customer.phone ?? '';
      _wechatController.text = customer.wechat ?? '';
      _addressController.text = customer.address ?? '';
      _sourceController.text = customer.source ?? '';
      _noteController.text = customer.note ?? '';
      _tenderExperienceController.text = customer.tenderExperience ?? '';
      _tenderQualificationController.text = customer.tenderQualification ?? '';
      _tenderBidderController.text = customer.tenderBidder ?? '';
      _localTeamStatusController.text = customer.localTeamStatus ?? '';
      _fundingStatusController.text = customer.fundingStatus ?? '';
      _tagsController.text = detail.tags.map((tag) => tag.name).join('，');
      setState(() {
        _stage = CustomerStage.fromDb(customer.stage);
        _grade = CustomerGrade.fromDb(customer.grade);
        _showMore = true;
        _loading = false;
        _baseline = _currentValue;
        _trackingChanges = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = '加载失败，请重试';
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.removeListener(_formValueChanged);
    }
    _nameController.dispose();
    _companyController.dispose();
    _customerNoController.dispose();
    _customerTypeController.dispose();
    _ownerController.dispose();
    _phoneController.dispose();
    _wechatController.dispose();
    _addressController.dispose();
    _sourceController.dispose();
    _noteController.dispose();
    _tagsController.dispose();
    _tenderExperienceController.dispose();
    _tenderQualificationController.dispose();
    _tenderBidderController.dispose();
    _localTeamStatusController.dispose();
    _fundingStatusController.dispose();
    super.dispose();
  }

  List<String> _parseTags(String value) => value
      .split(RegExp(r'[,，\n]'))
      .map((tag) => tag.trim())
      .where((tag) => tag.isNotEmpty)
      .toList();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final draft = CustomerDraft(
      name: _nameController.text,
      customerNo: _customerNoController.text,
      customerType: _customerTypeController.text,
      owner: _ownerController.text,
      company: _companyController.text,
      phone: _phoneController.text,
      wechat: _wechatController.text,
      address: _addressController.text,
      source: _sourceController.text,
      note: _noteController.text,
      tenderExperience: _tenderExperienceController.text,
      tenderQualification: _tenderQualificationController.text,
      tenderBidder: _tenderBidderController.text,
      localTeamStatus: _localTeamStatusController.text,
      fundingStatus: _fundingStatusController.text,
      stage: _stage,
      grade: _grade,
      tagNames: _parseTags(_tagsController.text),
    );
    try {
      final service = ref.read(customerServiceProvider);
      final duplicates = await service.findPotentialCustomerDuplicates(
        draft,
        excludeCustomerId: widget.customerId,
      );
      if (duplicates.isNotEmpty) {
        final continueSaving = await _confirmDuplicateCustomers(duplicates);
        if (!continueSaving || !mounted) return;
      }
      if (_isEditing) {
        await service.updateCustomer(widget.customerId!, draft);
        ref.read(customerRevisionProvider.notifier).refresh();
        if (mounted) {
          setState(() => _allowLeave = true);
          await WidgetsBinding.instance.endOfFrame;
          if (mounted) context.pop();
        }
      } else {
        final customerId = await service.createCustomer(draft);
        ref.read(customerRevisionProvider.notifier).refresh();
        if (mounted) {
          setState(() => _allowLeave = true);
          await WidgetsBinding.instance.endOfFrame;
          if (mounted) await _showCreatedActions(customerId);
        }
      }
    } on CustomerValidationException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('保存失败，请重试');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmDuplicateCustomers(
    List<CustomerDuplicateCandidate> duplicates,
  ) async {
    final shown = duplicates.take(3).toList(growable: false);
    final hasPhoneMatch = duplicates.any((item) => item.hasPhoneMatch);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(hasPhoneMatch ? '发现相同电话客户' : '发现可能重复的客户'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(hasPhoneMatch ? '请确认是否仍要保存：' : '名称或公司与现有客户相同：'),
                const SizedBox(height: AppTokens.s12),
                for (final duplicate in shown)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.s8),
                    child: Text(
                      '• ${duplicate.customer.name}'
                      '${duplicate.customer.company == null ? '' : ' · ${duplicate.customer.company}'}',
                    ),
                  ),
                if (duplicates.length > shown.length)
                  Text('另有 ${duplicates.length - shown.length} 条匹配记录'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('返回检查'),
              ),
              FilledButton(
                key: const ValueKey('confirm-duplicate-customer'),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('仍然保存'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _showCreatedActions(int customerId) async {
    final action = await showDialog<_CreatedAction>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('客户已创建'),
        content: const Text('接下来可以查看客户资料，或立即记录首条跟进。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _CreatedAction.view),
            child: const Text('查看客户'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _CreatedAction.followup),
            child: const Text('记录首条跟进'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (action) {
      case _CreatedAction.followup:
        context.go('/customers/$customerId/followups/new');
      case _CreatedAction.view:
      case null:
        context.go('/customers/$customerId');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? '编辑客户' : '新建客户')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? _LoadFailure(message: _loadError!, onRetry: _loadCustomer)
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.s16,
                  AppTokens.s8,
                  AppTokens.s16,
                  AppTokens.s32,
                ),
                children: [
                  if (!_isEditing) ...[
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        key: const ValueKey('customer-paste-parse'),
                        onPressed: _saving ? null : _openPasteDialog,
                        icon: const Icon(Icons.content_paste_go_outlined),
                        label: const Text('粘贴名片/签名快速填充'),
                      ),
                    ),
                  ],
                  TextFormField(
                    key: const ValueKey('customer-name'),
                    controller: _nameController,
                    autofocus: !_isEditing,
                    maxLength: 50,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: '客户名称',
                      hintText: '请输入客户名称',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? '客户名称不能为空'
                        : null,
                    onFieldSubmitted: (_) => _save(),
                  ),
                  const SizedBox(height: AppTokens.s8),
                  InkWell(
                    borderRadius: BorderRadius.circular(AppTokens.r8),
                    onTap: () => setState(() => _showMore = !_showMore),
                    child: SizedBox(
                      height: AppTokens.minTouchTarget,
                      child: Row(
                        children: [
                          const Icon(Icons.tune),
                          const SizedBox(width: AppTokens.s8),
                          const Expanded(child: Text('更多信息')),
                          Icon(
                            _showMore ? Icons.expand_less : Icons.expand_more,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showMore) ...[
                    const SizedBox(height: AppTokens.s8),
                    _TextField(controller: _companyController, label: '公司'),
                    ExpansionTile(
                      key: const ValueKey('customer-management-section'),
                      tilePadding: EdgeInsets.zero,
                      title: const Text('客户管理'),
                      children: [
                        _TextField(
                          controller: _customerNoController,
                          label: '客户编号',
                        ),
                        _TextField(
                          controller: _customerTypeController,
                          label: '客户类型',
                        ),
                        _TextField(controller: _ownerController, label: '负责人'),
                      ],
                    ),
                    _TextField(
                      controller: _phoneController,
                      label: '电话',
                      keyboardType: TextInputType.phone,
                    ),
                    _TextField(controller: _wechatController, label: '微信'),
                    _TextField(controller: _addressController, label: '地址'),
                    _TextField(controller: _sourceController, label: '来源'),
                    AppDropdownFormField<CustomerStage>(
                      initialValue: _stage,
                      decoration: const InputDecoration(labelText: '阶段'),
                      items: CustomerStage.values
                          .map(
                            (stage) => DropdownMenuItem(
                              value: stage,
                              child: Text(
                                stage.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _stage = value);
                      },
                    ),
                    const SizedBox(height: AppTokens.s12),
                    SegmentedButton<CustomerGrade>(
                      segments: CustomerGrade.values
                          .map(
                            (grade) => ButtonSegment(
                              value: grade,
                              label: Text('${grade.label} 级'),
                            ),
                          )
                          .toList(),
                      selected: {_grade},
                      onSelectionChanged: (selection) {
                        setState(() => _grade = selection.first);
                      },
                    ),
                    const SizedBox(height: AppTokens.s12),
                    TextFormField(
                      controller: _tagsController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: '标签',
                        hintText: '多个标签用逗号或换行分隔',
                      ),
                    ),
                    ExpansionTile(
                      key: const ValueKey('customer-tender-section'),
                      tilePadding: EdgeInsets.zero,
                      title: const Text('招投标能力'),
                      children: [
                        _TextField(
                          controller: _tenderExperienceController,
                          label: '招标经验',
                        ),
                        _TextField(
                          controller: _tenderQualificationController,
                          label: '投标资格',
                        ),
                        _TextField(
                          controller: _tenderBidderController,
                          label: '投标主体',
                        ),
                        _TextField(
                          controller: _localTeamStatusController,
                          label: '当地团队状态',
                        ),
                        _TextField(
                          controller: _fundingStatusController,
                          label: '资金状态',
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.s12),
                    TextFormField(
                      controller: _noteController,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(labelText: '备注'),
                    ),
                  ],
                  const SizedBox(height: AppTokens.s24),
                  FilledButton.icon(
                    key: const ValueKey('save-customer'),
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: AppTokens.s16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? '保存中' : '保存'),
                  ),
                ],
              ),
            ),
    ).protectUnsavedChanges(hasUnsavedChanges: _hasUnsavedChanges);
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    required this.label,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppTokens.s12),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label),
    ),
  );
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppTokens.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: AppTokens.s16),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('重试'),
          ),
        ],
      ),
    ),
  );
}

enum _CreatedAction { view, followup }
