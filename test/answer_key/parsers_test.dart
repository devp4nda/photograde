import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:photograde/core/errors/app_failure.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/features/answer_key/answer_key_models.dart';
import 'package:photograde/features/answer_key/parsers/answer_key_import_service.dart';
import 'package:photograde/features/answer_key/parsers/pdf_answer_key_parser.dart';

void main() {
  final service = AnswerKeyImportService();

  group('AnswerKeyImportService (all 5 offline formats, A–E)', () {
    test('parses CSV with A–E answers and warns when E is used on 4-choice exam', () async {
      const csvText = 'Question,Answer,Points\n1,A,1\n2,E,2\n3,c,1.5\n4,D,\n';
      final fiveChoice = await service.parseBytes(
        bytes: Uint8List.fromList(utf8.encode(csvText)),
        fileName: 'quiz1.csv',
        maxChoices: 5,
      );

      expect(fiveChoice.format.extension, 'csv');
      expect(fiveChoice.entries.length, 4);
      expect(fiveChoice.entries[1].choice, AnswerChoice.e);
      expect(fiveChoice.entries[1].points, 2.0);

      final fourChoice = await service.parseBytes(
        bytes: Uint8List.fromList(utf8.encode(csvText)),
        fileName: 'quiz1.csv',
        maxChoices: 4,
      );
      expect(fourChoice.entries.length, 3);
      expect(fourChoice.warnings.any((w) => w.questionNumber == 2), isTrue);
    });

    test('parses Excel (.xlsx) workbook with E', () async {
      final workbook = Excel.createExcel();
      final sheet = workbook['Sheet1'];
      sheet.appendRow([
        TextCellValue('Item'),
        TextCellValue('Key'),
        TextCellValue('Pts'),
      ]);
      sheet.appendRow([
        IntCellValue(1),
        TextCellValue('D'),
        IntCellValue(1),
      ]);
      sheet.appendRow([
        IntCellValue(2),
        TextCellValue('E'),
        DoubleCellValue(2.5),
      ]);
      sheet.appendRow([
        IntCellValue(3),
        TextCellValue('B'),
        IntCellValue(1),
      ]);
      final bytes = Uint8List.fromList(workbook.save()!);

      final result = await service.parseBytes(
        bytes: bytes,
        fileName: 'midterm_key.xlsx',
      );

      expect(result.entries.length, 3);
      expect(result.entries[0].choice, AnswerChoice.d);
      expect(result.entries[1].choice, AnswerChoice.e);
      expect(result.entries[1].points, 2.5);
      expect(result.entries[2].choice, AnswerChoice.b);
    });

    test('parses Markdown (.md) table and numbered lists', () async {
      const mdTable = '''
# Quiz Answer Key
| # | Answer | Points |
|---|--------|--------|
| 1 | **A**  | 1      |
| 2 | E      | 2      |
| 3 | D      | 1      |
''';
      final tableRes = await service.parseBytes(
        bytes: Uint8List.fromList(utf8.encode(mdTable)),
        fileName: 'key.md',
      );
      expect(tableRes.entries.length, 3);
      expect(tableRes.entries[1].choice, AnswerChoice.e);
      expect(tableRes.entries[1].points, 2.0);

      const mdList = '''
1. B
2) **E** (2 pts)
- 3: A
4. Explain photosynthesis in two sentences.
''';
      final listRes = await service.parseBytes(
        bytes: Uint8List.fromList(utf8.encode(mdList)),
        fileName: 'key_list.md',
      );
      expect(listRes.entries.length, 3);
      expect(listRes.entries[1].choice, AnswerChoice.e);
      expect(listRes.warnings.any((w) => w.questionNumber == 4), isTrue);
    });

    test('parses Word (.docx) XML paragraphs and tables', () async {
      const docXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:tbl>
      <w:tr><w:tc><w:p><w:r><w:t>Question</w:t></w:r></w:p></w:tc><w:tc><w:p><w:r><w:t>Answer</w:t></w:r></w:p></w:tc></w:tr>
      <w:tr><w:tc><w:p><w:r><w:t>1</w:t></w:r></w:p></w:tc><w:tc><w:p><w:r><w:t>C</w:t></w:r></w:p></w:tc></w:tr>
      <w:tr><w:tc><w:p><w:r><w:t>2</w:t></w:r></w:p></w:tc><w:tc><w:p><w:r><w:t>E</w:t></w:r></w:p></w:tc></w:tr>
      <w:tr><w:tc><w:p><w:r><w:t>3</w:t></w:r></w:p></w:tc><w:tc><w:p><w:r><w:t>B</w:t></w:r></w:p></w:tc></w:tr>
    </w:tbl>
  </w:body>
</w:document>''';

      final archive = Archive()
        ..addFile(
          ArchiveFile(
            'word/document.xml',
            utf8.encode(docXml).length,
            utf8.encode(docXml),
          ),
        );
      final docxBytes = Uint8List.fromList(ZipEncoder().encode(archive)!);

      final result = await service.parseBytes(
        bytes: docxBytes,
        fileName: 'teacher_key.docx',
      );
      expect(result.entries.length, 3);
      expect(
        result.entries.map((e) => e.choice).toList(),
        [AnswerChoice.c, AnswerChoice.e, AnswerChoice.b],
      );
    });

    test('parses PDF (.pdf) text answer key and warns on blank PDF', () async {
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Answer Key'),
              pw.Text('1. A'),
              pw.Text('2. E'),
              pw.Text('3. D'),
            ],
          ),
        ),
      );
      final pdfBytes = await doc.save();

      final result = await service.parseBytes(
        bytes: pdfBytes,
        fileName: 'exam_key.pdf',
      );
      expect(result.entries.length, 3);
      expect(
        result.entries.map((e) => e.choice).toList(),
        [AnswerChoice.a, AnswerChoice.e, AnswerChoice.d],
      );

      final blankDoc = pw.Document()..addPage(pw.Page(build: (_) => pw.SizedBox()));
      final blankRes = await service.parseBytes(
        bytes: await blankDoc.save(),
        fileName: 'scanned_only.pdf',
      );
      expect(blankRes.entries, isEmpty);
      expect(blankRes.warnings, isNotEmpty);
    });

    test('rejects legacy .xls with UnsupportedFileFormatFailure, handles corrupt .xlsx gracefully, and reads Excel rich-text cells', () async {
      expect(AnswerKeyFileFormat.fromFileName('legacy.xls'), isNull);
      await expectLater(
        service.parseBytes(
          bytes: Uint8List.fromList([1, 2, 3]),
          fileName: 'legacy.xls',
        ),
        throwsA(isA<UnsupportedFileFormatFailure>()),
      );

      final corruptXlsx = await service.parseBytes(
        bytes: Uint8List.fromList([0, 1, 2, 3]),
        fileName: 'corrupt.xlsx',
      );
      expect(corruptXlsx.entries, isEmpty);
      expect(corruptXlsx.warnings, isNotEmpty);

      final workbook = Excel.createExcel();
      final keySheet = workbook['AnswerKey'];
      keySheet.appendRow([TextCellValue('Q'), TextCellValue('Answer')]);
      keySheet.appendRow([
        IntCellValue(1),
        TextCellValue.span(
          const TextSpan(children: [TextSpan(text: 'C')]),
        ),
      ]);
      final richRes = await service.parseBytes(
        bytes: Uint8List.fromList(workbook.save()!),
        fileName: 'rich.xlsx',
      );
      expect(richRes.entries.length, 1);
      expect(richRes.entries.single.choice, AnswerChoice.c);
    });

    test('parses DOCX w:numPr numbered lists, multi-table DOCX, and malformed XML warning', () async {
      const multiDocXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:tbl>
      <w:tr><w:tc><w:p><w:r><w:t>Subject</w:t></w:r></w:p></w:tc><w:tc><w:p><w:r><w:t>Physics</w:t></w:r></w:p></w:tc></w:tr>
      <w:tr><w:tc><w:p><w:r><w:t>Room</w:t></w:r></w:p></w:tc><w:tc><w:p><w:r><w:t>302</w:t></w:r></w:p></w:tc></w:tr>
    </w:tbl>
    <w:tbl>
      <w:tr><w:tc><w:p><w:r><w:t>Q</w:t></w:r></w:p></w:tc><w:tc><w:p><w:r><w:t>Answer</w:t></w:r></w:p></w:tc></w:tr>
      <w:tr><w:tc><w:p><w:r><w:t>1</w:t></w:r></w:p></w:tc><w:tc><w:p><w:r><w:t>A</w:t></w:r></w:p></w:tc></w:tr>
      <w:tr><w:tc><w:p><w:r><w:t>2</w:t></w:r></w:p></w:tc><w:tc><w:p><w:r><w:t>D</w:t></w:r></w:p></w:tc></w:tr>
    </w:tbl>
    <w:p>
      <w:pPr><w:numPr><w:numId w:val="7"/></w:numPr></w:pPr>
      <w:r><w:t>B</w:t></w:r>
    </w:p>
    <w:p>
      <w:pPr><w:numPr><w:numId w:val="7"/></w:numPr></w:pPr>
      <w:r><w:t>E</w:t></w:r>
    </w:p>
  </w:body>
</w:document>''';

      Uint8List zipDocx(String xml) {
        final archive = Archive()
          ..addFile(ArchiveFile('word/document.xml', utf8.encode(xml).length, utf8.encode(xml)));
        return Uint8List.fromList(ZipEncoder().encode(archive)!);
      }

      final multiRes = await service.parseBytes(
        bytes: zipDocx(multiDocXml),
        fileName: 'multi_numpr.docx',
      );
      expect(multiRes.entries.length, 2);
      expect(multiRes.entries.map((e) => e.choice), [AnswerChoice.a, AnswerChoice.d]);

      const numOnlyXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:p><w:pPr><w:numPr><w:numId w:val="4"/></w:numPr></w:pPr><w:r><w:t>B</w:t></w:r></w:p>
    <w:p><w:pPr><w:numPr><w:numId w:val="4"/></w:numPr></w:pPr><w:r><w:t>E</w:t></w:r></w:p>
  </w:body>
</w:document>''';
      final numRes = await service.parseBytes(
        bytes: zipDocx(numOnlyXml),
        fileName: 'numpr.docx',
      );
      expect(numRes.entries.map((e) => e.questionNumber), [1, 2]);
      expect(numRes.entries.map((e) => e.choice), [AnswerChoice.b, AnswerChoice.e]);

      final malformedRes = await service.parseBytes(
        bytes: zipDocx('<w:document><w:body><w:p>unclosed'),
        fileName: 'broken.docx',
      );
      expect(malformedRes.entries, isEmpty);
      expect(malformedRes.warnings, isNotEmpty);
    });

    test('extracts Flate-compressed PDF fallback streams and parses Markdown BOM & pts weights', () async {
      const contentStream = 'BT (1. A) Tj [(2. ) (E)] TJ ET';
      final compressed = const ZLibEncoder().encode(latin1.encode(contentStream));
      final pdfBytes = Uint8List.fromList([
        ...latin1.encode('%PDF-1.4\n1 0 obj\n<< /Filter /FlateDecode >>\nstream\n'),
        ...compressed,
        ...latin1.encode('\nendstream\nendobj\n'),
      ]);
      final extracted = PdfAnswerKeyParser.extractTextFallback(pdfBytes);
      expect(extracted, contains('1. A'));
      expect(extracted, contains('2. E'));

      const mdWithBom = '\uFEFF1. A (1.5 pts.)\n2. C\n';
      final mdRes = await service.parseBytes(
        bytes: Uint8List.fromList(utf8.encode(mdWithBom)),
        fileName: 'bom_weights.md',
        defaultPoints: 2.0,
      );
      expect(mdRes.entries.length, 2);
      expect(mdRes.entries[0].points, 1.5);
      expect(mdRes.entries[1].points, 2.0);
    });
  });
}
