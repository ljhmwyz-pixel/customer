/// 离线名片 / 邮件签名 / 聊天简介文本解析器。
///
/// 不依赖网络或大模型，基于常见中英文标签与格式规则提取核心客户字段，
/// 用于在「新建客户」页快速预填表单，用户确认后再保存。
class ParsedCustomerText {
  const ParsedCustomerText({
    this.name,
    this.company,
    this.phone,
    this.wechat,
    this.email,
    this.address,
  });

  final String? name;
  final String? company;
  final String? phone;
  final String? wechat;
  final String? email;
  final String? address;

  bool get isEmpty =>
      name == null &&
      company == null &&
      phone == null &&
      wechat == null &&
      email == null &&
      address == null;
}

class ContactTextParser {
  ContactTextParser._();

  static final _emailRegex = RegExp(
    r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}',
  );
  static final _phoneRegex = RegExp(
    r'(?:\+?\d{1,3}[\s\-]?)?(?:\(?\d{2,4}\)?[\s\-]?)?\d{3,4}[\s\-]?\d{3,4}(?:[\s\-]?\d{2,4})?',
  );
  static final _companySuffixRegex = RegExp(
    r'(公司|集团|医院|诊所|中心|科技|医疗|器械|实业|贸易|有限|Co\.?,?\s*Ltd\.?|Ltd\.?|Inc\.?|LLC|GmbH|Medical|Healthcare|Hospital|Clinic|Group|Corp\.?)',
    caseSensitive: false,
  );

  static ParsedCustomerText parse(String rawText) {
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) return const ParsedCustomerText();

    String? name;
    String? company;
    String? phone;
    String? wechat;
    String? email;
    String? address;

    final unlabelled = <String>[];

    for (final line in lines) {
      final emailMatch = _emailRegex.firstMatch(line);
      if (emailMatch != null && email == null) {
        email = emailMatch.group(0);
      }

      final labelled = _extractLabelled(line);
      if (labelled != null) {
        final (key, value) = labelled;
        switch (key) {
          case 'name':
            name ??= value;
          case 'company':
            company ??= value;
          case 'phone':
            phone ??= _cleanPhone(value) ?? value;
          case 'wechat':
            wechat ??= value;
          case 'email':
            email ??= _emailRegex.firstMatch(value)?.group(0) ?? value;
          case 'address':
            address ??= value;
        }
        continue;
      }

      if (phone == null) {
        final foundPhone = _extractPhoneFromLine(line);
        if (foundPhone != null) {
          phone = foundPhone;
          if (line.replaceAll(foundPhone, '').trim().isEmpty) continue;
        }
      }

      if (emailMatch != null &&
          line.replaceAll(emailMatch.group(0)!, '').trim().isEmpty) {
        continue;
      }

      unlabelled.add(line);
    }

    for (final line in unlabelled) {
      if (company == null && _companySuffixRegex.hasMatch(line)) {
        company = line;
        continue;
      }
      if (name == null &&
          !line.contains('@') &&
          !RegExp(r'^\d+$').hasMatch(line) &&
          line.length <= 50) {
        name = line;
      }
    }

    if (name == null && company != null) {
      name = company.length > 50 ? company.substring(0, 50) : company;
    }

    return ParsedCustomerText(
      name: name,
      company: company,
      phone: phone,
      wechat: wechat,
      email: email,
      address: address,
    );
  }

  static (String, String)? _extractLabelled(String line) {
    final match = RegExp(
      r'^(姓名|联系人|客户名称|客户|Name|Contact|公司|企业|单位|Company|Org|电话|手机|座机|联系方式|Tel|Phone|Mobile|Mob|WhatsApp|WA|微信|微信号|WeChat|WX|邮箱|电子邮件|Email|E-mail|Mail|地址|办公地址|国家|地区|Address|Addr)\s*[:：]\s*(.+)$',
      caseSensitive: false,
    ).firstMatch(line);
    if (match == null) return null;
    final rawKey = match.group(1)!.toLowerCase();
    final value = match.group(2)!.trim();
    if (value.isEmpty) return null;

    if (const {'姓名', '联系人', '客户名称', '客户', 'name', 'contact'}.contains(rawKey)) {
      return ('name', value);
    }
    if (const {'公司', '企业', '单位', 'company', 'org'}.contains(rawKey)) {
      return ('company', value);
    }
    if (const {
      '电话',
      '手机',
      '座机',
      '联系方式',
      'tel',
      'phone',
      'mobile',
      'mob',
      'whatsapp',
      'wa',
    }.contains(rawKey)) {
      return ('phone', value);
    }
    if (const {'微信', '微信号', 'wechat', 'wx'}.contains(rawKey)) {
      return ('wechat', value);
    }
    if (const {'邮箱', '电子邮件', 'email', 'e-mail', 'mail'}.contains(rawKey)) {
      return ('email', value);
    }
    if (const {'地址', '办公地址', '国家', '地区', 'address', 'addr'}.contains(rawKey)) {
      return ('address', value);
    }
    return null;
  }

  static String? _extractPhoneFromLine(String line) {
    for (final match in _phoneRegex.allMatches(line)) {
      final candidate = _cleanPhone(match.group(0)!);
      if (candidate != null) return candidate;
    }
    return null;
  }

  static String? _cleanPhone(String raw) {
    final trimmed = raw.trim();
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 15) return null;
    return trimmed;
  }
}
