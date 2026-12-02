import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/models/enums.dart';
import 'omr_template_spec.dart';

class OmrPdfGenerator {
  Future<Uint8List> generate({
    required OmrTemplateType templateType,
    required int activeItemCount,
    int choiceCount = 5,
    String examTitle = 'Multiple-Choice Answer Sheet',
    String className = '',
    DateTime? examDate,
  }) {
    final effectiveDate = examDate ?? DateTime.now();
    return Isolate.run(
      () => _generateSync(
        templateType: templateType,
        activeItemCount: activeItemCount,
        choiceCount: choiceCount,
        examTitle: examTitle,
        className: className,
        examDate: effectiveDate,
      ),
    );
  }

  static Future<Uint8List> _generateSync({
    required OmrTemplateType templateType,
    required int activeItemCount,
    required int choiceCount,
    required String examTitle,
    required String className,
    required DateTime examDate,
  }) {
    final spec = OmrTemplateSpec.forType(templateType, choiceCount: choiceCount);
    final bubbles = spec.bubblesForItemCount(activeItemCount);
    final itemCount = activeItemCount.clamp(1, templateType.maxItems);
    final dateText = DateFormat('yyyy-MM-dd').format(examDate);
    final choiceLabel = spec.choiceCount == 4 ? 'A-D' : 'A-E';

    final doc = pw.Document(title: examTitle, author: 'PhotoGrade');

    const pageFormat = PdfPageFormat.a4;
    const horizontalMargin = 28.0;
    const topMargin = 24.0;
    const bottomMargin = 22.0;

    final usableW = pageFormat.width - horizontalMargin * 2;
    const gridW = 524.0;
    final effectiveGridW = math.min(usableW, gridW);
    final gridH = effectiveGridW / spec.frameAspectRatio;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.fromLTRB(
          horizontalMargin,
          topMargin,
          horizontalMargin,
          bottomMargin,
        ),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _buildHeaderBox(
                examTitle: examTitle,
                className: className,
                templateType: templateType,
                choiceLabel: choiceLabel,
                itemCount: itemCount,
                dateText: dateText,
              ),
              pw.SizedBox(height: 14),
              pw.Center(
                child: pw.SizedBox(
                  width: effectiveGridW,
                  height: gridH,
                  child: pw.CustomPaint(
                    size: PdfPoint(effectiveGridW, gridH),
                    painter: (canvas, size) {
                      _paintOmrGrid(
                        document: context.document,
                        canvas: canvas,
                        size: size,
                        spec: spec,
                        bubbles: bubbles,
                        itemCount: itemCount,
                      );
                    },
                  ),
                ),
              ),
              pw.Spacer(),
              _buildFooterRow(
                templateType: templateType,
                itemCount: itemCount,
                choiceLabel: choiceLabel,
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildHeaderBox({
    required String examTitle,
    required String className,
    required OmrTemplateType templateType,
    required String choiceLabel,
    required int itemCount,
    required String dateText,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey700, width: 1),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      examTitle,
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      className.isEmpty
                          ? 'PhotoGrade Sheet - ${templateType.displayName} ($choiceLabel)'
                          : '$className - ${templateType.displayName} ($choiceLabel)',
                      style: const pw.TextStyle(
                        fontSize: 9.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Container(
                width: 96,
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey600, width: 0.9),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'SCORE',
                      style: pw.TextStyle(
                        fontSize: 7.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 12),
                    pw.Text(
                      '       / $itemCount',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Text(
                  'Name: _________________________________________',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  'ID / Date: $dateText',
                  style: const pw.TextStyle(fontSize: 9.5),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Instructions: Shade the circle completely using dark pen or pencil. Keep the 4 black corner squares clear.',
            style: const pw.TextStyle(
              fontSize: 8.5,
              color: PdfColors.grey700,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooterRow({
    required OmrTemplateType templateType,
    required int itemCount,
    required String choiceLabel,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          'Template ID: ${templateType.id} ($itemCount items, $choiceLabel)',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
        pw.Text(
          'Generated Offline by PhotoGrade',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ],
    );
  }

  static void _paintOmrGrid({
    required PdfDocument document,
    required PdfGraphics canvas,
    required PdfPoint size,
    required OmrTemplateSpec spec,
    required List<OmrBubbleSpec> bubbles,
    required int itemCount,
  }) {
    final inset = size.x * spec.fiducialCenterInsetRatio;
    final innerW = size.x - inset * 2;
    final innerH = size.y - inset * 2;
    final fidSize = innerW * spec.fiducialSizeRatio;

    double toX(double u) => inset + u * innerW;
    double toY(double v) => size.y - (inset + v * innerH);

    _paintFiducials(
      canvas: canvas,
      toX: toX,
      toY: toY,
      innerW: innerW,
      innerH: innerH,
      fidSize: fidSize,
    );

    final font = PdfFont.helvetica(document);
    final boldFont = PdfFont.helveticaBold(document);
    final labelFontSize = switch (spec.type) {
      OmrTemplateType.items20 => 9.5,
      OmrTemplateType.items50 => 8.2,
      OmrTemplateType.items100 => 7.0,
    };
    final bubbleFontSize = switch (spec.type) {
      OmrTemplateType.items20 => 7.2,
      OmrTemplateType.items50 => 6.4,
      OmrTemplateType.items100 => 5.2,
    };

    _paintChoiceHeaders(
      canvas: canvas,
      boldFont: boldFont,
      spec: spec,
      itemCount: itemCount,
      labelFontSize: labelFontSize,
      toX: toX,
      toY: toY,
    );
    _paintQuestionNumbers(
      canvas: canvas,
      boldFont: boldFont,
      spec: spec,
      itemCount: itemCount,
      labelFontSize: labelFontSize,
      toX: toX,
      toY: toY,
    );
    _paintBubbles(
      canvas: canvas,
      font: font,
      bubbles: bubbles,
      innerW: innerW,
      innerH: innerH,
      bubbleFontSize: bubbleFontSize,
      toX: toX,
      toY: toY,
    );
  }

  static void _paintFiducials({
    required PdfGraphics canvas,
    required double Function(double) toX,
    required double Function(double) toY,
    required double innerW,
    required double innerH,
    required double fidSize,
  }) {
    final halfFid = fidSize / 2;
    canvas.setFillColor(PdfColors.black);
    for (final (u, v) in const [
      (0.0, 0.0),
      (1.0, 0.0),
      (1.0, 1.0),
      (0.0, 1.0),
    ]) {
      final cx = toX(u);
      final cy = toY(v);
      canvas.drawRect(cx - halfFid, cy - halfFid, fidSize, fidSize);
      canvas.fillPath();
    }

    canvas
      ..setStrokeColor(PdfColors.grey300)
      ..setLineWidth(0.5);
    canvas.drawRect(
      toX(0.032),
      toY(0.972),
      innerW * 0.936,
      innerH * 0.944,
    );
    canvas.strokePath();
  }

  static void _paintChoiceHeaders({
    required PdfGraphics canvas,
    required PdfFont boldFont,
    required OmrTemplateSpec spec,
    required int itemCount,
    required double labelFontSize,
    required double Function(double) toX,
    required double Function(double) toY,
  }) {
    final activeChoices = AnswerChoice.forCount(spec.choiceCount);
    final colCount = ((itemCount - 1) ~/ spec.type.rowsPerColumn) + 1;
    canvas.setFillColor(PdfColors.grey800);
    for (var col = 0; col < colCount; col++) {
      final startU = spec.colStartUs[col];
      final headerV = spec.rowStartV - spec.rowStepV * 0.85;
      for (var c = 0; c < activeChoices.length; c++) {
        final cx = toX(startU + c * spec.choiceStepU);
        final cy = toY(headerV);
        canvas.drawString(
          boldFont,
          labelFontSize,
          activeChoices[c].label,
          cx - labelFontSize * 0.32,
          cy - labelFontSize * 0.3,
        );
      }
    }
  }

  static void _paintQuestionNumbers({
    required PdfGraphics canvas,
    required PdfFont boldFont,
    required OmrTemplateSpec spec,
    required int itemCount,
    required double labelFontSize,
    required double Function(double) toX,
    required double Function(double) toY,
  }) {
    for (var q = 1; q <= itemCount; q++) {
      final pos = spec.questionLabelPosition(q);
      final lx = toX(pos.u);
      final ly = toY(pos.v);
      canvas
        ..setFillColor(PdfColors.black)
        ..drawString(
          boldFont,
          labelFontSize,
          '$q.',
          lx,
          ly - labelFontSize * 0.35,
        );
    }
  }

  static void _paintBubbles({
    required PdfGraphics canvas,
    required PdfFont font,
    required List<OmrBubbleSpec> bubbles,
    required double innerW,
    required double innerH,
    required double bubbleFontSize,
    required double Function(double) toX,
    required double Function(double) toY,
  }) {
    for (final b in bubbles) {
      final cx = toX(b.u);
      final cy = toY(b.v);
      final r = (b.radiusU * innerW + b.radiusV * innerH) / 2;

      canvas
        ..setStrokeColor(PdfColors.grey800)
        ..setLineWidth(0.85)
        ..drawEllipse(cx, cy, r, r)
        ..strokePath();

      canvas
        ..setFillColor(PdfColors.grey500)
        ..drawString(
          font,
          bubbleFontSize,
          b.choice.label,
          cx - bubbleFontSize * 0.32,
          cy - bubbleFontSize * 0.34,
        );
    }
  }
}
