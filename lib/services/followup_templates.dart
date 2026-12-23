/// 外贸与医疗器械销售高频跟进话术模板（中/英双语，纯离线）。
enum FollowupTemplateCategory {
  quote('报价跟进'),
  sample('样品跟进'),
  tenderReg('招标与注册'),
  orderRepurchase('订单与复购'),
  relationship('关系维护');

  const FollowupTemplateCategory(this.label);
  final String label;
}

class FollowupTemplate {
  const FollowupTemplate({
    required this.id,
    required this.category,
    required this.title,
    required this.zhBody,
    required this.enBody,
    required this.suggestedNextAction,
  });

  final String id;
  final FollowupTemplateCategory category;
  final String title;
  final String zhBody;
  final String enBody;
  final String suggestedNextAction;

  String render({required bool english, String? customerName}) {
    final name = customerName?.trim();
    final replacement = (name == null || name.isEmpty)
        ? (english ? 'Partner' : '您好')
        : name;
    final template = english ? enBody : zhBody;
    return template.replaceAll('{customer}', replacement);
  }
}

const List<FollowupTemplate> kFollowupTemplates = [
  FollowupTemplate(
    id: 'quote-feedback',
    category: FollowupTemplateCategory.quote,
    title: '催报价反馈',
    zhBody: '{customer} 您好，之前发出的报价单不知贵司内部是否已评估完成？如有目标价格、配置或交期方面的疑问，欢迎随时沟通，我们可以配合调整方案。',
    enBody:
        'Hi {customer}, hope you are doing well. Just following up on our recent quotation — have you had a chance to review it with your team? Please let us know if you need any adjustment on pricing, specifications, or lead time.',
    suggestedNextAction: '确认客户对报价和目标价的内部反馈',
  ),
  FollowupTemplate(
    id: 'quote-expiry',
    category: FollowupTemplateCategory.quote,
    title: '报价即将到期提醒',
    zhBody: '{customer} 您好，提醒一下此前发送的报价单即将到期。若近期有采购计划，我们可以为您锁定当前价格和优先排产名额，期待您的回复。',
    enBody:
        'Hi {customer}, a friendly reminder that our previous quotation is approaching its validity date. If you plan to proceed soon, we can help lock in the current pricing and production slot.',
    suggestedNextAction: '确认是否延期报价或推进下单',
  ),
  FollowupTemplate(
    id: 'sample-arrival',
    category: FollowupTemplateCategory.sample,
    title: '样品签收与测试安排',
    zhBody: '{customer} 您好，物流显示样品已签收，想确认一下外包装和型号是否完好，以及贵司预计何时安排临床/实验室测试？如需操作指导视频或技术资料我随时发您。',
    enBody:
        'Hi {customer}, tracking shows the samples have arrived safely. Could you confirm everything is in good condition and let us know your expected testing schedule? Happy to share technical docs or setup support anytime.',
    suggestedNextAction: '跟进样品测试排期与测试负责人',
  ),
  FollowupTemplate(
    id: 'sample-report',
    category: FollowupTemplateCategory.sample,
    title: '催样品测试结果',
    zhBody: '{customer} 您好，样品寄出已有一段时间，想了解目前的测试进展和初步反馈如何？如果测试过程中有任何细节需要技术团队配合，我们随时响应。',
    enBody:
        'Hi {customer}, just checking in on the sample evaluation. How is the testing going so far, and is there any technical feedback or question our team can help address?',
    suggestedNextAction: '获取正式样品测试结论并推进报价/订单',
  ),
  FollowupTemplate(
    id: 'tender-docs',
    category: FollowupTemplateCategory.tenderReg,
    title: '招标准备文件确认',
    zhBody: '{customer} 您好，临近项目投标节点，想再核对一下授权书、资质证书和技术偏离表等文件是否已齐全，避免临近截止日出现遗漏。',
    enBody:
        'Hi {customer}, with the tender deadline approaching, I wanted to double-check if all required documents (authorization letter, certificates, and technical specs) are ready on your side.',
    suggestedNextAction: '核对投标授权与资质文件清单',
  ),
  FollowupTemplate(
    id: 'reg-progress',
    category: FollowupTemplateCategory.tenderReg,
    title: '产品注册进度跟进',
    zhBody: '{customer} 您好，想跟进一下目前本地注册的审批阶段，是否有监管机构的新补件要求？如有需要我司补充的 CFS、ISO 或检测报告请随时告知。',
    enBody:
        'Hi {customer}, checking in on the local registration progress. Has the authority requested any supplementary documents (CFS, ISO, or test reports) that we should prepare?',
    suggestedNextAction: '确认注册审评节点与补件需求',
  ),
  FollowupTemplate(
    id: 'repurchase-check',
    category: FollowupTemplateCategory.orderRepurchase,
    title: '老客户复购与库存回访',
    zhBody: '{customer} 您好，上一批货物交付已有一段时间，想了解终端使用反馈和当前库存消耗情况。如需安排下一批补货，我可以提前为您预留产线与船期。',
    enBody:
        'Hi {customer}, hope the previous shipment is performing well in the market. Checking in on your current stock level — let us know if you would like to plan the next replenishment order ahead of lead time.',
    suggestedNextAction: '确认库存消耗速度与下次补货时间',
  ),
  FollowupTemplate(
    id: 'silent-reactivate',
    category: FollowupTemplateCategory.relationship,
    title: '久未联系温和激活',
    zhBody: '{customer} 您好，好久未联系，近来业务一切顺利吗？近期我们在相关型号上更新了资料与供货周期，若贵司近期有新项目或替代评估需求，随时联系我。',
    enBody:
        'Hi {customer}, it has been a while — hope everything is going great on your side. We recently updated our product lineup and lead times; feel free to reach out if any new project or supplier evaluation comes up.',
    suggestedNextAction: '确认客户近期是否有新项目或替代需求',
  ),
];
