import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/core/errors/app_failure.dart';
import 'package:photograde/features/classes/roster_importer.dart';

void main() {
  group('RosterImportService', () {
    test('handles "Student ID, Full Name" and "Student ID, Student Name" without header collision', () {
      const csv1 =
          'Student ID,Full Name\n2026-001,"Cruz, Ana"\n2026-002,"Reyes, Bob"\n';
      final r1 = RosterImportService.parseFile(
        bytes: Uint8List.fromList(utf8.encode(csv1)),
        fileName: 'roster1.csv',
      );
      expect(r1.length, 2);
      expect(r1[0], (studentCode: '2026-001', fullName: 'Cruz, Ana'));
      expect(r1[1], (studentCode: '2026-002', fullName: 'Reyes, Bob'));

      const csv2 =
          '\uFEFFStudent ID,Student Name\n2026-003,Maria Santos\n';
      final r2 = RosterImportService.parseFile(
        bytes: Uint8List.fromList(utf8.encode(csv2)),
        fileName: 'roster2.csv',
      );
      expect(r2, [(studentCode: '2026-003', fullName: 'Maria Santos')]);
    });

    test('handles reversed "Name, LRN" headers, banner rows, and headerless 2-col CSV', () {
      const csvWithBanner = '''
University of Mindanao - Class List
BSIT 2A Algorithms
Full Name,LRN
"Lim, Carla",400192837
''';
      final bannerRes = RosterImportService.parseFile(
        bytes: Uint8List.fromList(utf8.encode(csvWithBanner)),
        fileName: 'banner.csv',
      );
      expect(bannerRes, [(studentCode: '400192837', fullName: 'Lim, Carla')]);

      const headerless = '2026-010,Alice\n2026-011,Bob\n';
      final headlessRes = RosterImportService.parseFile(
        bytes: Uint8List.fromList(utf8.encode(headerless)),
        fileName: 'raw.csv',
      );
      expect(headlessRes, [
        (studentCode: '2026-010', fullName: 'Alice'),
        (studentCode: '2026-011', fullName: 'Bob'),
      ]);
    });

    test('reads multi-sheet .xlsx when Sheet1 is empty and preserves rich-text TextSpan values', () {
      final workbook = Excel.createExcel();
      // Leave Sheet1 empty, put roster in Sheet2.
      final roster = workbook['Roster'];
      roster.appendRow([
        TextCellValue('Student ID'),
        TextCellValue.span(
          const TextSpan(
            children: [
              TextSpan(text: 'Full '),
              TextSpan(text: 'Name'),
            ],
          ),
        ),
      ]);
      roster.appendRow([
        IntCellValue(2026005),
        TextCellValue.span(
          const TextSpan(
            children: [
              TextSpan(text: 'Tan, '),
              TextSpan(text: 'Marco'),
            ],
          ),
        ),
      ]);
      final bytes = Uint8List.fromList(workbook.save()!);

      final parsed = RosterImportService.parseFile(
        bytes: bytes,
        fileName: 'class_list.xlsx',
      );
      expect(parsed, [(studentCode: '2026005', fullName: 'Tan, Marco')]);
    });

    test('rejects legacy .xls and corrupt .xlsx files with typed AppFailures', () {
      expect(
        () => RosterImportService.parseFile(
          bytes: Uint8List.fromList([1, 2, 3, 4]),
          fileName: 'old.xls',
        ),
        throwsA(isA<UnsupportedFileFormatFailure>()),
      );
      expect(
        () => RosterImportService.parseFile(
          bytes: Uint8List.fromList([1, 2, 3, 4]),
          fileName: 'broken.xlsx',
        ),
        throwsA(isA<CorruptFileFailure>()),
      );
    });
  });
}
