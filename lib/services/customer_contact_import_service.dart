import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:excel/excel.dart';
import 'package:xml/xml.dart';

import '../data/database.dart';
import '../models/enums.dart';

class CustomerContactImportRow {
  const CustomerContactImportRow({required this.line, required this.values});

  final int line;
  final Map<String, String> values;

  CustomerContactImportRow withValues(Map<String, String> updates) =>
      CustomerContactImportRow(
        line: line,
        values: Map<String, String>.unmodifiable({...values, ...updates}),
      );

  String? get customerNo => _value('客户编号');
  String? get name => _value('客户名称');
  String? get company => _value('公司');
  String? get country => _value('国家/地区');
  String? get customerType => _value('客户类型');
  String? get owner => _value('负责人');
  String? get phone => _value('电话');
  String? get wechat => _value('微信');
  String? get address => _value('地址');
  String? get source => _value('来源');
  String? get note => _value('备注');
  String? get stage => _value('客户阶段');
  String? get grade => _value('客户等级');
  String? get tenderExperience => _value('招投标经验');
  String? get tenderQualification => _value('投标资格');
  String? get tenderBidder => _value('投标主体');
  String? get localTeamStatus => _value('当地团队');
  String? get fundingStatus => _value('资金状态');
  String? get contactName => _value('联系人姓名');
  String? get contactPosition => _value('联系人职位');
  String? get contactPhone => _value('联系人电话');
  String? get contactEmail => _value('联系人邮箱');
  String? get contactWhatsapp => _value('联系人 WhatsApp');
  String? get communicationPreference => _value('沟通偏好');
  String? get contactNote => _value('联系人备注');
  String? get decisionMaker => _value('是否决策人');

  String? _value(String key) {
    final value = values[key]?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}

class CustomerContactImportIssue {
  const CustomerContactImportIssue({
    required this.line,
    required this.field,
    required this.message,
  });

  final int line;
  final String field;
  final String message;
}

class CustomerContactImportPreview {
  const CustomerContactImportPreview({
    required this.rows,
    required this.issues,
    required this.headers,
  });

  final List<CustomerContactImportRow> rows;
  final List<CustomerContactImportIssue> issues;
  final List<String> headers;

  int get validCount => rows.length - issues.map((e) => e.line).toSet().length;
  bool get canImport => issues.isEmpty && rows.isNotEmpty;
}

class CustomerContactImportResult {
  const CustomerContactImportResult({
    required this.createdCustomers,
    required this.updatedCustomers,
    required this.createdContacts,
    required this.updatedContacts,
  });

  final int createdCustomers;
  final int updatedCustomers;
  final int createdContacts;
  final int updatedContacts;
}

class CustomerContactImportService {
  CustomerContactImportService(this.database);

  final AppDatabase database;

  static const headers = <String>[
    '客户编号',
    '客户名称',
    '公司',
    '国家/地区',
    '客户类型',
    '负责人',
    '电话',
    '微信',
    '地址',
    '来源',
    '备注',
    '客户阶段',
    '客户等级',
    '招投标经验',
    '投标资格',
    '投标主体',
    '当地团队',
    '资金状态',
    '联系人姓名',
    '联系人职位',
    '联系人电话',
    '联系人邮箱',
    '联系人 WhatsApp',
    '沟通偏好',
    '是否决策人',
    '联系人备注',
  ];

  static const _headerAliases = <String, String>{
    '客户': '客户名称',
    '等级': '客户等级',
    '招标经验': '招投标经验',
    '联系人WhatsApp': '联系人 WhatsApp',
    '联系人whatsapp': '联系人 WhatsApp',
  };

  /// 生成标准 `.xlsx` 导入模板，避免 Excel 打开无 BOM CSV 时乱码或转存 GBK。
  Uint8List buildTemplateXlsx() {
    final workbook = Excel.createExcel();
    const sheetName = '客户联系人导入模板';
    workbook.rename('Sheet1', sheetName);
    final sheet = workbook[sheetName];
    sheet.appendRow([for (final header in headers) TextCellValue(header)]);
    final encoded = workbook.encode();
    if (encoded == null) throw const FormatException('无法生成导入模板');
    return Uint8List.fromList(encoded);
  }

  /// 生成带 UTF-8 BOM 的 `.csv` 导入模板。
  Uint8List buildTemplateCsv() =>
      Uint8List.fromList(utf8.encode('\uFEFF${headers.join(',')}\r\n'));

  CustomerContactImportPreview preview(
    Uint8List bytes, {
    String? fileName,
    String? mimeType,
  }) {
    final decoded = _decode(bytes, fileName: fileName, mimeType: mimeType);
    return revalidate(decoded.rows, headers: decoded.headers);
  }

  CustomerContactImportPreview revalidate(
    List<CustomerContactImportRow> rows, {
    List<String>? headers,
  }) {
    final issues = <CustomerContactImportIssue>[];
    final seenNumbers = <String>{};
    for (final row in rows) {
      if (row.name == null) {
        issues.add(
          CustomerContactImportIssue(
            line: row.line,
            field: '客户名称',
            message: '客户名称不能为空',
          ),
        );
      } else if (row.name!.length > 50) {
        issues.add(
          CustomerContactImportIssue(
            line: row.line,
            field: '客户名称',
            message: '客户名称不能超过 50 个字符',
          ),
        );
      }
      final no = row.customerNo;
      if (no != null && !seenNumbers.add(no)) {
        issues.add(
          CustomerContactImportIssue(
            line: row.line,
            field: '客户编号',
            message: '文件内客户编号重复：$no',
          ),
        );
      }
      if (row.contactEmail != null && !_validEmail(row.contactEmail!)) {
        issues.add(
          CustomerContactImportIssue(
            line: row.line,
            field: '联系人邮箱',
            message: '联系人邮箱格式无效',
          ),
        );
      }
      if (row.stage != null && _stage(row.stage!) == null) {
        issues.add(
          CustomerContactImportIssue(
            line: row.line,
            field: '客户阶段',
            message: '客户阶段无效：${row.stage}',
          ),
        );
      }
      if (row.grade != null && _grade(row.grade!) == null) {
        issues.add(
          CustomerContactImportIssue(
            line: row.line,
            field: '客户等级',
            message: '客户等级无效：${row.grade}',
          ),
        );
      }
      if (row.contactName != null &&
          row.customerNo == null &&
          row.name == null) {
        issues.add(
          CustomerContactImportIssue(
            line: row.line,
            field: '客户名称',
            message: '联系人无法归属客户',
          ),
        );
      }
    }
    return CustomerContactImportPreview(
      rows: List<CustomerContactImportRow>.unmodifiable(rows),
      issues: List<CustomerContactImportIssue>.unmodifiable(issues),
      headers: List<String>.unmodifiable(
        headers ?? (rows.isEmpty ? const [] : rows.first.values.keys),
      ),
    );
  }

  Future<CustomerContactImportResult> importPreview(
    CustomerContactImportPreview preview,
  ) async {
    if (!preview.canImport) throw const FormatException('导入文件存在错误');
    var createdCustomers = 0;
    var updatedCustomers = 0;
    var createdContacts = 0;
    var updatedContacts = 0;
    await database.transaction(() async {
      final existing = {
        for (final customer in await database.customerDao.allCustomers())
          if (customer.customerNo != null) customer.customerNo!: customer,
      };
      final existingByCompanyCountry = <String, CustomerRow>{};
      final ambiguousCompanyCountry = <String>{};
      for (final customer in await database.customerDao.allCustomers()) {
        final company = customer.company?.trim();
        final country = customer.country?.trim();
        if (company == null ||
            company.isEmpty ||
            country == null ||
            country.isEmpty) {
          continue;
        }
        final key = '$company\u0000$country';
        if (existingByCompanyCountry.containsKey(key)) {
          ambiguousCompanyCountry.add(key);
        } else {
          existingByCompanyCountry[key] = customer;
        }
      }
      for (final row in preview.rows) {
        final stage = _stage(row.stage ?? '') ?? CustomerStage.potential;
        final grade = _grade(row.grade ?? '') ?? CustomerGrade.c;
        final companyKey = row.company == null || row.country == null
            ? null
            : '${row.company!.trim()}\u0000${row.country!.trim()}';
        final current = row.customerNo != null
            ? existing[row.customerNo]
            : companyKey == null || ambiguousCompanyCountry.contains(companyKey)
            ? null
            : existingByCompanyCountry[companyKey];
        late int id;
        if (current == null) {
          id = await database.customerDao.insertCustomer(
            name: row.name!,
            customerNo: row.customerNo,
            customerType: row.customerType,
            owner: row.owner ?? '本人',
            company: row.company,
            country: row.country,
            phone: row.phone,
            wechat: row.wechat,
            address: row.address,
            source: row.source,
            note: row.note,
            tenderExperience: row.tenderExperience,
            tenderQualification: row.tenderQualification,
            tenderBidder: row.tenderBidder,
            localTeamStatus: row.localTeamStatus,
            fundingStatus: row.fundingStatus,
            stage: stage,
            grade: grade,
          );
          createdCustomers++;
        } else {
          id = current.id;
          Value<String?> mergeField(String? incoming) =>
              incoming == null ? const Value.absent() : Value(incoming);
          await database.customerDao.updateCustomer(
            id,
            name: row.name,
            customerNo: mergeField(row.customerNo),
            customerType: mergeField(row.customerType),
            owner: row.owner,
            company: mergeField(row.company),
            country: mergeField(row.country),
            phone: mergeField(row.phone),
            wechat: mergeField(row.wechat),
            address: mergeField(row.address),
            source: mergeField(row.source),
            note: mergeField(row.note),
            tenderExperience: mergeField(row.tenderExperience),
            tenderQualification: mergeField(row.tenderQualification),
            tenderBidder: mergeField(row.tenderBidder),
            localTeamStatus: mergeField(row.localTeamStatus),
            fundingStatus: mergeField(row.fundingStatus),
            stage: row.stage == null ? null : stage,
            grade: row.grade == null ? null : grade,
          );
          updatedCustomers++;
        }
        if (row.contactName != null) {
          final contacts = await database.contactDao.listOf(id);
          final contact = contacts
              .where((c) => c.name == row.contactName)
              .firstOrNull;
          if (contact == null) {
            await database.contactDao.insertContact(
              customerId: id,
              name: row.contactName!,
              position: row.contactPosition,
              phone: row.contactPhone,
              email: row.contactEmail,
              whatsapp: row.contactWhatsapp,
              communicationPreference: row.communicationPreference,
              note: row.contactNote,
              isDecisionMaker: _bool(row.decisionMaker),
            );
            createdContacts++;
          } else {
            Value<String?> mergeContactField(String? incoming) =>
                incoming == null ? const Value.absent() : Value(incoming);
            await database.contactDao.updateContact(
              contact.id,
              name: row.contactName,
              position: mergeContactField(row.contactPosition),
              phone: mergeContactField(row.contactPhone),
              email: mergeContactField(row.contactEmail),
              whatsapp: mergeContactField(row.contactWhatsapp),
              communicationPreference: mergeContactField(
                row.communicationPreference,
              ),
              note: mergeContactField(row.contactNote),
              isDecisionMaker: row.decisionMaker == null
                  ? contact.isDecisionMaker
                  : _bool(row.decisionMaker),
            );
            updatedContacts++;
          }
        }
      }
    });
    return CustomerContactImportResult(
      createdCustomers: createdCustomers,
      updatedCustomers: updatedCustomers,
      createdContacts: createdContacts,
      updatedContacts: updatedContacts,
    );
  }

  _DecodedImportTable _decode(
    Uint8List bytes, {
    String? fileName,
    String? mimeType,
  }) {
    if (bytes.isEmpty) {
      throw const FormatException('所选文件为空，请先填写模板后再导入');
    }
    if (_isLegacyXls(bytes)) {
      throw const FormatException(
        '暂不支持旧版 .xls 格式，请在 Excel / WPS 中另存为 .xlsx 后再导入',
      );
    }
    if (_isZipArchive(bytes)) {
      return _decodeXlsx(bytes);
    }
    if (_looksLikeCsv(bytes, fileName: fileName, mimeType: mimeType)) {
      return _csv(_decodeCsvText(bytes));
    }
    throw const FormatException('仅支持 .xlsx 或 .csv 文件');
  }

  _DecodedImportTable _decodeXlsx(Uint8List bytes) {
    try {
      return _decodeXlsxOoxml(bytes);
    } on FormatException {
      rethrow;
    } catch (_) {
      return _decodeXlsxWithExcelPackage(bytes);
    }
  }

  /// 直接解析 OOXML (`sharedStrings.xml` + 首个工作表 XML)，
  /// 规避 `excel` 包解析 WPS / Microsoft Excel 样式表 (`styles.xml`) 时崩溃的问题。
  _DecodedImportTable _decodeXlsxOoxml(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final entries = <String, ArchiveFile>{};
    for (final file in archive.files) {
      if (!file.isFile) continue;
      final normalized = _normalizeZipPath(file.name);
      entries[normalized.toLowerCase()] = file;
    }

    final sharedStrings = _readSharedStrings(entries['xl/sharedstrings.xml']);
    final sheetPath = _resolveFirstSheetPath(entries);
    if (sheetPath == null) {
      throw const FormatException('不是有效的 Excel (.xlsx) 文件，未找到工作表');
    }
    final sheetEntry = entries[sheetPath.toLowerCase()];
    if (sheetEntry == null) {
      throw const FormatException('Excel 文件工作表缺失');
    }

    final sheetDoc = XmlDocument.parse(_readZipUtf8(sheetEntry));
    final sheetData = sheetDoc
        .descendants
        .whereType<XmlElement>()
        .where((e) => e.name.local == 'sheetData')
        .firstOrNull;
    if (sheetData == null) {
      return const _DecodedImportTable(headers: [], rows: []);
    }

    final rawRows = <({int line, List<String> cells})>[];
    var fallbackLine = 0;
    for (final rowElement in sheetData.childElements) {
      if (rowElement.name.local != 'row') continue;
      fallbackLine++;
      final line =
          int.tryParse(rowElement.getAttribute('r') ?? '') ?? fallbackLine;
      final cells = <String>[];
      for (final cell in rowElement.childElements) {
        if (cell.name.local != 'c') continue;
        final ref = cell.getAttribute('r');
        final colIndex = _columnIndexFromRef(ref) ?? cells.length;
        while (cells.length <= colIndex) {
          cells.add('');
        }
        cells[colIndex] = _readCellText(cell, sharedStrings);
      }
      if (cells.any((value) => value.trim().isNotEmpty)) {
        rawRows.add((line: line, cells: cells));
      }
    }

    return _buildTableFromMatrix(rawRows);
  }

  _DecodedImportTable _decodeXlsxWithExcelPackage(Uint8List bytes) {
    final workbook = Excel.decodeBytes(bytes);
    if (workbook.tables.isEmpty) {
      throw const FormatException('Excel 文件没有工作表');
    }
    final sheet = workbook.tables.values.first;
    if (sheet.rows.isEmpty) {
      return const _DecodedImportTable(headers: [], rows: []);
    }
    final rawRows = <({int line, List<String> cells})>[];
    for (var i = 0; i < sheet.rows.length; i++) {
      final cells = [
        for (final cell in sheet.rows[i])
          _normalizeExcelCellValue(cell?.value?.toString() ?? ''),
      ];
      if (cells.any((value) => value.trim().isNotEmpty)) {
        rawRows.add((line: i + 1, cells: cells));
      }
    }
    return _buildTableFromMatrix(rawRows);
  }

  _DecodedImportTable _buildTableFromMatrix(
    List<({int line, List<String> cells})> rawRows,
  ) {
    if (rawRows.isEmpty) {
      return const _DecodedImportTable(headers: [], rows: []);
    }
    final header = [
      for (final cell in rawRows.first.cells) _normalizeHeader(cell),
    ];
    if (!header.contains('客户名称')) {
      throw const FormatException(
        '未识别到「客户名称」表头，请使用本页下载的导入模板，并保留第一行表头',
      );
    }
    final result = <CustomerContactImportRow>[];
    for (var i = 1; i < rawRows.length; i++) {
      final record = rawRows[i];
      final values = <String, String>{};
      for (var c = 0; c < header.length && c < record.cells.length; c++) {
        if (header[c].isNotEmpty) {
          values[header[c]] = record.cells[c];
        }
      }
      if (values.values.every((value) => value.trim().isEmpty)) continue;
      result.add(CustomerContactImportRow(line: record.line, values: values));
    }
    return _DecodedImportTable(
      headers: header.where((h) => h.isNotEmpty).toList(),
      rows: result,
    );
  }

  _DecodedImportTable _csv(String text) {
    final cleaned = text.startsWith('\uFEFF') ? text.substring(1) : text;
    final delimiter = _detectCsvDelimiter(cleaned);
    final records = <List<String>>[];
    var row = <String>[];
    var field = StringBuffer();
    var quoted = false;
    for (var i = 0; i < cleaned.length; i++) {
      final char = cleaned[i];
      if (char == '"') {
        if (quoted && i + 1 < cleaned.length && cleaned[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = !quoted;
        }
      } else if (char == delimiter && !quoted) {
        row.add(field.toString());
        field = StringBuffer();
      } else if ((char == '\n' || char == '\r') && !quoted) {
        if (char == '\r' && i + 1 < cleaned.length && cleaned[i + 1] == '\n') {
          i++;
        }
        row.add(field.toString());
        field = StringBuffer();
        if (row.any((v) => v.trim().isNotEmpty)) records.add(row);
        row = <String>[];
      } else {
        field.write(char);
      }
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      if (row.any((v) => v.trim().isNotEmpty)) records.add(row);
    }
    if (records.isEmpty) {
      return const _DecodedImportTable(headers: [], rows: []);
    }
    final rawRows = <({int line, List<String> cells})>[
      for (var i = 0; i < records.length; i++) (line: i + 1, cells: records[i]),
    ];
    return _buildTableFromMatrix(rawRows);
  }

  static String _decodeCsvText(Uint8List bytes) {
    if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
      return _decodeUtf16(bytes.sublist(2), littleEndian: true);
    }
    if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
      return _decodeUtf16(bytes.sublist(2), littleEndian: false);
    }
    final payload =
        bytes.length >= 3 &&
            bytes[0] == 0xEF &&
            bytes[1] == 0xBB &&
            bytes[2] == 0xBF
        ? bytes.sublist(3)
        : bytes;
    try {
      return utf8.decode(payload);
    } on FormatException {
      throw const FormatException(
        'CSV 文件不是 UTF-8 编码（可能是 Excel 默认的 GBK 编码）。请直接使用本页下载的 .xlsx 模板，或在 Excel 中另存为「.xlsx」或「CSV UTF-8」后再导入',
      );
    }
  }

  static String _decodeUtf16(Uint8List bytes, {required bool littleEndian}) {
    final length = bytes.length ~/ 2;
    final units = List<int>.filled(length, 0);
    for (var i = 0; i < length; i++) {
      final b0 = bytes[i * 2];
      final b1 = bytes[i * 2 + 1];
      units[i] = littleEndian ? (b0 | (b1 << 8)) : ((b0 << 8) | b1);
    }
    return String.fromCharCodes(units);
  }

  static String _detectCsvDelimiter(String text) {
    final firstLineEnd = text.indexOf(RegExp(r'[\r\n]'));
    final firstLine = firstLineEnd == -1
        ? text
        : text.substring(0, firstLineEnd);
    if (!firstLine.contains(',') && firstLine.contains(';')) return ';';
    if (!firstLine.contains(',') && firstLine.contains('\t')) return '\t';
    return ',';
  }

  static String _normalizeHeader(String raw) {
    final trimmed = raw.replaceFirst(RegExp(r'^\uFEFF'), '').trim();
    return _headerAliases[trimmed] ?? trimmed;
  }

  static bool _isZipArchive(Uint8List bytes) =>
      bytes.length >= 4 &&
      bytes[0] == 0x50 &&
      bytes[1] == 0x4B &&
      (bytes[2] == 0x03 || bytes[2] == 0x05 || bytes[2] == 0x07) &&
      (bytes[3] == 0x04 || bytes[3] == 0x06 || bytes[3] == 0x08);

  static bool _isLegacyXls(Uint8List bytes) =>
      bytes.length >= 8 &&
      bytes[0] == 0xD0 &&
      bytes[1] == 0xCF &&
      bytes[2] == 0x11 &&
      bytes[3] == 0xE0 &&
      bytes[4] == 0xA1 &&
      bytes[5] == 0xB1 &&
      bytes[6] == 0x1A &&
      bytes[7] == 0xE1;

  static bool _looksLikeCsv(
    Uint8List bytes, {
    String? fileName,
    String? mimeType,
  }) {
    final lowerName = fileName?.toLowerCase() ?? '';
    final lowerMime = mimeType?.toLowerCase() ?? '';
    if (lowerName.endsWith('.csv') ||
        lowerMime.contains('csv') ||
        lowerMime.contains('comma-separated') ||
        lowerMime == 'text/plain') {
      return true;
    }
    if (bytes.length >= 2 &&
        ((bytes[0] == 0xFF && bytes[1] == 0xFE) ||
            (bytes[0] == 0xFE && bytes[1] == 0xFF))) {
      return true;
    }
    if (lowerName.isNotEmpty &&
        lowerName.contains('.') &&
        !lowerName.endsWith('.xlsx')) {
      return false;
    }
    final sampleLength = bytes.length < 512 ? bytes.length : 512;
    for (var i = 0; i < sampleLength; i++) {
      if (bytes[i] == 0) return false;
    }
    return true;
  }

  static String _normalizeZipPath(String path) =>
      path.replaceAll('\\', '/').replaceFirst(RegExp(r'^/+'), '');

  static String _readZipUtf8(ArchiveFile file) {
    final content = file.content;
    final rawBytes = content is Uint8List
        ? content
        : Uint8List.fromList(List<int>.from(content as List));
    return utf8.decode(rawBytes, allowMalformed: true);
  }

  static List<String> _readSharedStrings(ArchiveFile? file) {
    if (file == null) return const [];
    final doc = XmlDocument.parse(_readZipUtf8(file));
    final strings = <String>[];
    for (final si in doc.descendants.whereType<XmlElement>()) {
      if (si.name.local != 'si') continue;
      final buffer = StringBuffer();
      for (final t in si.descendants.whereType<XmlElement>()) {
        if (t.name.local == 't') buffer.write(t.innerText);
      }
      strings.add(buffer.toString());
    }
    return strings;
  }

  static String? _resolveFirstSheetPath(Map<String, ArchiveFile> entries) {
    final workbookFile = entries['xl/workbook.xml'];
    final relsFile = entries['xl/_rels/workbook.xml.rels'];
    if (workbookFile != null && relsFile != null) {
      final workbookDoc = XmlDocument.parse(_readZipUtf8(workbookFile));
      final firstSheet = workbookDoc.descendants
          .whereType<XmlElement>()
          .where((e) => e.name.local == 'sheet')
          .firstOrNull;
      final relId = firstSheet?.attributes
          .where((a) => a.name.local == 'id')
          .firstOrNull
          ?.value;
      if (relId != null && relId.isNotEmpty) {
        final relsDoc = XmlDocument.parse(_readZipUtf8(relsFile));
        for (final rel in relsDoc.descendants.whereType<XmlElement>()) {
          if (rel.name.local != 'Relationship') continue;
          if (rel.getAttribute('Id') != relId) continue;
          final target = rel.getAttribute('Target');
          if (target == null || target.isEmpty) continue;
          final normalized = _normalizeZipPath(target);
          if (normalized.startsWith('xl/')) return normalized;
          return 'xl/$normalized';
        }
      }
    }
    if (entries.containsKey('xl/worksheets/sheet1.xml')) {
      return 'xl/worksheets/sheet1.xml';
    }
    final fallback =
        entries.keys
            .where((k) => k.startsWith('xl/worksheets/') && k.endsWith('.xml'))
            .toList()
          ..sort();
    return fallback.firstOrNull;
  }

  static int? _columnIndexFromRef(String? ref) {
    if (ref == null || ref.isEmpty) return null;
    var index = 0;
    var foundLetters = false;
    for (var i = 0; i < ref.length; i++) {
      final code = ref.codeUnitAt(i);
      if (code >= 65 && code <= 90) {
        index = index * 26 + (code - 64);
        foundLetters = true;
      } else if (code >= 97 && code <= 122) {
        index = index * 26 + (code - 96);
        foundLetters = true;
      } else {
        break;
      }
    }
    return foundLetters ? index - 1 : null;
  }

  static String _readCellText(XmlElement cell, List<String> sharedStrings) {
    final type = cell.getAttribute('t');
    if (type == 'inlineStr') {
      final buffer = StringBuffer();
      for (final t in cell.descendants.whereType<XmlElement>()) {
        if (t.name.local == 't') buffer.write(t.innerText);
      }
      return buffer.toString();
    }
    final valueElement = cell.childElements
        .where((e) => e.name.local == 'v')
        .firstOrNull;
    final raw = valueElement?.innerText ?? '';
    if (raw.isEmpty) return '';
    if (type == 's') {
      final idx = int.tryParse(raw.trim());
      if (idx != null && idx >= 0 && idx < sharedStrings.length) {
        return sharedStrings[idx];
      }
      return '';
    }
    if (type == 'b') {
      return raw.trim() == '1' ? '是' : '否';
    }
    if (type == null || type == 'n') {
      return _normalizeExcelCellValue(raw);
    }
    return raw;
  }

  static String _normalizeExcelCellValue(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return raw;
    if (RegExp(r'^-?\d+\.0+$').hasMatch(trimmed)) {
      return trimmed.substring(0, trimmed.indexOf('.'));
    }
    if (RegExp(r'^-?\d+(\.\d+)?[eE][+-]?\d+$').hasMatch(trimmed)) {
      final parsed = double.tryParse(trimmed);
      if (parsed != null && parsed.isFinite && parsed == parsed.truncateToDouble()) {
        return parsed.toInt().toString();
      }
    }
    return raw;
  }

  static bool _validEmail(String value) {
    final parts = value.split('@');
    return parts.length == 2 &&
        parts.first.isNotEmpty &&
        parts.last.contains('.');
  }

  static bool _bool(String? value) =>
      {'是', '是的', 'true', '1', 'yes'}.contains(value?.trim().toLowerCase());
  static CustomerStage? _stage(String value) => CustomerStage.values
      .where((e) => e.dbValue == value || e.label == value)
      .firstOrNull;
  static CustomerGrade? _grade(String value) => CustomerGrade.values
      .where(
        (e) =>
            e.dbValue == value.toLowerCase() || e.label == value.toUpperCase(),
      )
      .firstOrNull;
}

class _DecodedImportTable {
  const _DecodedImportTable({required this.headers, required this.rows});

  final List<String> headers;
  final List<CustomerContactImportRow> rows;
}
