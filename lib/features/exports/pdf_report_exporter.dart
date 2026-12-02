import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/models/entities.dart';
import '../../core/utils/score_format.dart';
import 'grade_export_dataset.dart';

class PdfGradeReportExporter implements GradeExporter {
  static final PdfColor _zinc900 = PdfColor.fromInt(0xFF18181B);
  static final PdfColor _zinc700 = PdfColor.fromInt(0xFF3F3F46);

  @override
  Future<Uint8List> exportDataset(GradeExportDataset dataset) {
    final exam = dataset.exam;
    final schoolClass = dataset.schoolClass;
    final analytics = dataset.analytics;
    final sortedSubs = dataset.submissions;

    final doc = pw.Document(
      title: '${exam.title} - Grade Report',
      author: 'PhotoGrade',
    );

    final classLabel = schoolClass == null
        ? ''
        : '${schoolClass.name}${schoolClass.subject.isEmpty ? '' : ' - ${schoolClass.subject}'}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    exam.title,
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (classLabel.isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      classLabel,
                      style: const pw.TextStyle(
                        fontSize: 11,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Exam Date: ${DateFormat('yyyy-MM-dd').format(exam.examDate)}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text(
                    'Passing: ${exam.passingPercent.toStringAsFixed(0)}% | ${exam.erasurePolicyLabel}',
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(4),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _kpiCell('Graded', '${analytics.gradedCount}'),
                _kpiCell(
                  'Class Average',
                  formatPercent(analytics.averagePercent),
                ),
                _kpiCell(
                  'Pass Rate',
                  formatPercent(analytics.passRatePercent),
                ),
                _kpiCell(
                  'High / Low',
                  '${analytics.highestPercent.toStringAsFixed(0)}% / ${analytics.lowestPercent.toStringAsFixed(0)}%',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Student Grades',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9.5,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: _zinc900),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerLeft,
            headers: const [
              '#',
              'Student ID',
              'Student Name',
              'Score',
              'Percent',
              'Erasures',
              'Result',
            ],
            data: [
              for (var i = 0; i < sortedSubs.length; i++)
                [
                  '${i + 1}',
                  sortedSubs[i].studentCode.isEmpty
                      ? '-'
                      : sortedSubs[i].studentCode,
                  sortedSubs[i].submission.studentNameSnapshot,
                  '${formatPoints(sortedSubs[i].submission.earnedPoints)} / ${formatPoints(sortedSubs[i].submission.maxPoints)}',
                  formatPercent(sortedSubs[i].submission.percentage),
                  '${sortedSubs[i].submission.erasureCount}',
                  GradeFormatter.resultLabel(sortedSubs[i].submission.passed),
                ],
            ],
          ),
          if (analytics.gradedCount > 0 && analytics.itemStats.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Most Missed Questions',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(color: _zinc700),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headers: const ['Item', 'Key', 'Correct', '% Correct'],
              data: [
                for (final stat in analytics.mostMissedItems.take(10))
                  [
                    'Q${stat.questionNumber}',
                    stat.correctChoice.label,
                    '${stat.correctCount}/${stat.totalSubmissions}',
                    formatPercent(stat.correctPercent),
                  ],
              ],
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  Future<Uint8List> export({
    required SchoolClass schoolClass,
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<SubmissionWithResponses> submissions,
  }) {
    final dataset = GradeExportDataset.build(
      schoolClass: schoolClass,
      exam: exam,
      answerKey: answerKey,
      submissions: submissions,
    );
    return exportDataset(dataset);
  }

  pw.Widget _kpiCell(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
        ),
      ],
    );
  }
}
