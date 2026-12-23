import 'package:customer/features/customers/contact_actions.dart';
import 'package:customer/services/followup_templates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('跟进话术模板支持中英文渲染与客户名替换', () {
    final quote = kFollowupTemplates.first;
    final zh = quote.render(english: false, customerName: '星河医疗');
    final en = quote.render(english: true, customerName: 'MedTech');

    expect(zh, contains('星河医疗'));
    expect(en, contains('MedTech'));
    expect(zh, isNot(contains('{customer}')));
    expect(en, isNot(contains('{customer}')));
  });

  test('WhatsApp 与 Email URI 构建正确过滤无效输入', () {
    expect(
      buildWhatsAppUri('+49 30 1234-5678')?.toString(),
      'https://wa.me/493012345678',
    );
    expect(buildWhatsAppUri('123'), isNull);
    expect(
      buildEmailUri(' sales@medtech.de ')?.toString(),
      'mailto:sales@medtech.de',
    );
    expect(buildEmailUri('invalid-email'), isNull);
  });
}
