import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'cv_builder.dart';

/// Words the PDF needs, passed in so they come from the ARB files.
class CvPdfTexts {
  const CvPdfTexts({
    required this.heading,
    required this.about,
    required this.skills,
    required this.experiences,
    required this.education,
    required this.certifications,
    required this.verified,
    required this.months,
    required this.footer,
    this.educationLevel,
  });

  final String heading;
  final String about;
  final String skills;
  final String experiences;
  final String education;
  final String certifications;
  final String verified;
  final String Function(int months) months;
  final String footer;

  /// The CV's education level, already in words.
  final String? educationLevel;
}

/// One-page CV as a PDF (F-AI-03: "tampilan di aplikasi dan PDF"), in an
/// ATS-friendly layout: one column, plain black text, standard section
/// headings in capitals, no tables, columns, icons or colour, so recruiting
/// software and printers read it as written. Uses the same [Cv] the
/// applicant sends, so the PDF never says more than the app.
Future<Uint8List> buildCvPdf(Cv cv, CvPdfTexts texts) async {
  final doc = pw.Document(
    title: '${texts.heading} ${cv.name}',
    author: cv.name,
  );
  const ink = PdfColor.fromInt(0xFF212121);
  const muted = PdfColor.fromInt(0xFF555555);

  pw.Widget section(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title.toUpperCase(),
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 1,
            color: ink,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Container(height: 0.6, color: ink),
      ],
    ),
  );

  pw.Widget bullet(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 2),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(width: 12, child: pw.Text('-')),
        pw.Expanded(child: pw.Text(text)),
      ],
    ),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.symmetric(horizontal: 48, vertical: 40),
      theme: pw.ThemeData.withFont().copyWith(
        defaultTextStyle: const pw.TextStyle(
          fontSize: 10.5,
          lineSpacing: 2,
          color: ink,
        ),
      ),
      footer: (context) => pw.Text(
        texts.footer,
        style: const pw.TextStyle(fontSize: 8, color: muted),
      ),
      build: (context) => [
        pw.Text(
          cv.name.toUpperCase(),
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        if (cv.district.isNotEmpty) ...[
          pw.SizedBox(height: 2),
          pw.Text(cv.district, style: const pw.TextStyle(color: muted)),
        ],
        if (cv.summary.isNotEmpty) ...[
          section(texts.about),
          pw.Text(cv.summary, textAlign: pw.TextAlign.justify),
        ],
        if (cv.experiences.isNotEmpty) ...[
          section(texts.experiences),
          for (final e in cv.experiences) ...[
            pw.Text(
              e.title,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            if (e.verified || (e.months ?? 0) > 0)
              pw.Text(
                [
                  if ((e.months ?? 0) > 0) texts.months(e.months!),
                  if (e.verified) texts.verified,
                ].join(' | '),
                style: const pw.TextStyle(color: muted),
              ),
            if (e.description.isNotEmpty) bullet(e.description),
            pw.SizedBox(height: 8),
          ],
        ],
        if (cv.skills.isNotEmpty) ...[
          section(texts.skills),
          for (final skill in cv.skills) bullet(skill),
        ],
        if (texts.educationLevel != null) ...[
          section(texts.education),
          pw.Text(texts.educationLevel!),
        ],
        if (cv.certifications.isNotEmpty) ...[
          section(texts.certifications),
          for (final c in cv.certifications) bullet(c),
        ],
      ],
    ),
  );
  return doc.save();
}
