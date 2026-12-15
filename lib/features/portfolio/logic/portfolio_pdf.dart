import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/portfolio_repository.dart';

/// Words the PDF needs, passed in so they come from the ARB files.
class PortfolioPdfTexts {
  const PortfolioPdfTexts({
    required this.heading,
    required this.verified,
    required this.months,
    required this.footer,
    required this.about,
    required this.skills,
    required this.education,
    required this.certifications,
    required this.experiences,
    required this.present,
    required this.monthYear,
  });

  final String heading;
  final String verified;
  final String Function(int months) months;
  final String footer;
  final String about;
  final String skills;
  final String education;
  final String certifications;
  final String experiences;

  /// End of the date range for work still going on ("Januari 2023 - sekarang").
  final String present;

  /// "Januari 2023".
  final String Function(DateTime month) monthYear;
}

/// The CV part of the portfolio: who the worker is, all from their own
/// profile. Nothing here is generated (F-AI-03 rule applies to the PDF too).
class PortfolioOwner {
  const PortfolioOwner({
    required this.name,
    this.district = '',
    this.photo,
    this.facts = const [],
    this.about = '',
    this.educationLevel,
    this.skills = const [],
    this.certifications = const [],
  });

  final String name;
  final String district;

  /// Profile photo bytes, shown at the top right.
  final Uint8List? photo;

  /// Short track-record lines already in words, e.g. "Akun terverifikasi".
  final List<String> facts;
  final String about;

  /// Education level already in words.
  final String? educationLevel;
  final List<String> skills;
  final List<String> certifications;
}

/// "Januari 2023 - Februari 2023", "Januari 2023 - sekarang", or "" when
/// there are no dates.
String periodText(
  DateTime? start,
  DateTime? end, {
  required String Function(DateTime month) monthYear,
  required String present,
}) {
  if (start == null && end == null) return '';
  if (start == null) return monthYear(end!);
  final from = monthYear(start);
  if (end == null) return '$from - $present';
  if (end.year == start.year && end.month == start.month) return from;
  return '$from - ${monthYear(end)}';
}

String projectPeriod(Project p, PortfolioPdfTexts texts) => periodText(
  p.startedOn,
  p.endedOn,
  monthYear: texts.monthYear,
  present: texts.present,
);

/// Builds the portfolio PDF on the phone (PRD F-AI-02: target under 30 s for
/// 5 projects), laid out like a CV: photo and name on top, then about,
/// skills, education, certificates, and the projects with their dates.
/// [photos] maps a storage path to its bytes; at most four photos per project
/// are placed so the file stays small enough to share.
Future<Uint8List> buildPortfolioPdf({
  required PortfolioOwner owner,
  required List<Project> projects,
  required Map<String, Uint8List> photos,
  required PortfolioPdfTexts texts,
}) async {
  final doc = pw.Document(
    title: '${texts.heading} ${owner.name}',
    author: owner.name,
  );
  // ATS-friendly: one column, plain ink, capital section headings over a
  // thin rule; photos stay because this is a portfolio.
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
        pw.SizedBox(width: 10, child: pw.Text('-')),
        pw.Expanded(child: pw.Text(text)),
      ],
    ),
  );

  final header = pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              owner.name.toUpperCase(),
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            if (owner.district.isNotEmpty)
              pw.Text(owner.district, style: const pw.TextStyle(color: muted)),
            pw.SizedBox(height: 4),
            pw.Text(
              texts.heading,
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            for (final fact in owner.facts)
              pw.Text(
                fact,
                style: const pw.TextStyle(fontSize: 10, color: muted),
              ),
          ],
        ),
      ),
      if (owner.photo != null) ...[
        pw.SizedBox(width: 16),
        pw.ClipRRect(
          horizontalRadius: 8,
          verticalRadius: 8,
          child: pw.Image(
            pw.MemoryImage(owner.photo!),
            width: 96,
            height: 96,
            fit: pw.BoxFit.cover,
          ),
        ),
      ],
    ],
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
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
      ),
      build: (context) => [
        header,
        if (owner.about.isNotEmpty) ...[
          section(texts.about),
          pw.Text(owner.about),
        ],
        if (owner.skills.isNotEmpty) ...[
          section(texts.skills),
          for (final skill in owner.skills) bullet(skill),
        ],
        if (owner.educationLevel != null) ...[
          section(texts.education),
          pw.Text(owner.educationLevel!),
        ],
        if (owner.certifications.isNotEmpty) ...[
          section(texts.certifications),
          for (final c in owner.certifications) bullet(c),
        ],
        if (projects.isNotEmpty) section(texts.experiences),
        for (final p in projects) ...[
          pw.SizedBox(height: 8),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Text(
                  p.title,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
              if (projectPeriod(p, texts).isNotEmpty) ...[
                pw.SizedBox(width: 12),
                pw.Text(
                  projectPeriod(p, texts),
                  style: const pw.TextStyle(fontSize: 10, color: muted),
                ),
              ],
            ],
          ),
          if (p.verified || (p.months != null && p.months! > 0))
            pw.Text(
              [
                if (p.verified) texts.verified,
                if (p.months != null && p.months! > 0) texts.months(p.months!),
              ].join(' | '),
              style: const pw.TextStyle(fontSize: 10, color: muted),
            ),
          if (p.description.isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Text(p.description),
          ],
          if (p.photoPaths.any(photos.containsKey)) ...[
            pw.SizedBox(height: 6),
            pw.Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final path
                    in p.photoPaths.where(photos.containsKey).take(4))
                  pw.Image(
                    pw.MemoryImage(photos[path]!),
                    width: 120,
                    height: 120,
                    fit: pw.BoxFit.cover,
                  ),
              ],
            ),
          ],
        ],
      ],
    ),
  );
  return doc.save();
}
