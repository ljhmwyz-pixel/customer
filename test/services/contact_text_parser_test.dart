import 'package:customer/services/contact_text_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('解析中文名片文本提取姓名、公司、电话、微信与地址', () {
    final parsed = ContactTextParser.parse('''
张伟
华东医疗科技有限公司
电话：138-0013-8000
微信：zhangwei_med
地址：上海市浦东新区张江高科技园区
''');

    expect(parsed.name, '张伟');
    expect(parsed.company, '华东医疗科技有限公司');
    expect(parsed.phone, '138-0013-8000');
    expect(parsed.wechat, 'zhangwei_med');
    expect(parsed.address, '上海市浦东新区张江高科技园区');
  });

  test('解析英文外贸邮件签名提取姓名、公司、电话、邮箱与地址', () {
    final parsed = ContactTextParser.parse('''
John Smith
MedTech GmbH
Tel: +49 30 12345678
Email: john@medtech.de
Address: Berlin, Germany
''');

    expect(parsed.name, 'John Smith');
    expect(parsed.company, 'MedTech GmbH');
    expect(parsed.phone, '+49 30 12345678');
    expect(parsed.email, 'john@medtech.de');
    expect(parsed.address, 'Berlin, Germany');
  });

  test('空文本返回空结果', () {
    expect(ContactTextParser.parse('   \n  ').isEmpty, isTrue);
  });
}
