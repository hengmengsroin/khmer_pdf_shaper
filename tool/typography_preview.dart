import 'dart:io';

import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> main(List<String> args) async {
  final doc = pw.Document();
  const paragraph = 'ស្វាគមន៍ អតិថិជន កម្ពុជា។ ខាងក្រោម ជា ព័ត៌មាន ទំនិញ '
      'តម្លៃ និង លក្ខខណ្ឌ នៃ ការដឹកជញ្ជូន។ សូម អរគុណ។';
  pw.Widget panel(pw.Widget child) => pw.Container(
        width: 290,
        padding: const pw.EdgeInsets.all(10),
        decoration:
            pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400)),
        child: child,
      );
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a5,
    margin: const pw.EdgeInsets.all(28),
    build: (_) =>
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text('KHMER PDF SHAPER / TYPOGRAPHY',
          style: const pw.TextStyle(fontSize: 10)),
      pw.SizedBox(height: 12),
      KhmerText('ការរៀបចំអត្ថបទ',
          style:
              const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 22)),
      pw.SizedBox(height: 16),
      pw.Text('LEFT ALIGNED', style: const pw.TextStyle(fontSize: 9)),
      panel(KhmerText(paragraph, style: const pw.TextStyle(fontSize: 11))),
      pw.SizedBox(height: 12),
      pw.Text('JUSTIFIED (EXISTING SPACES)',
          style: const pw.TextStyle(fontSize: 9)),
      panel(KhmerText(paragraph,
          textAlign: pw.TextAlign.justify,
          style: const pw.TextStyle(fontSize: 11))),
      pw.SizedBox(height: 12),
      pw.Text('TWO-LINE PRODUCT DESCRIPTION',
          style: const pw.TextStyle(fontSize: 9)),
      pw.Container(
          width: 135,
          padding: const pw.EdgeInsets.all(6),
          decoration:
              pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400)),
          child: KhmerText(
              'ផលិតផល កម្ពុជា គុណភាពខ្ពស់ សម្រាប់ អតិថិជន HIDDEN_TEXT',
              maxLines: 2,
              overflow: KhmerTextOverflow.ellipsis,
              style: const pw.TextStyle(
                  fontSize: 12, fontWeight: pw.FontWeight.bold))),
      pw.SizedBox(height: 12),
      pw.Text('ONE-LINE SKU', style: const pw.TextStyle(fontSize: 9)),
      pw.Container(
          width: 135,
          padding: const pw.EdgeInsets.all(6),
          decoration:
              pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400)),
          child: KhmerText('SKU-2026-12345678901234567890',
              maxLines: 1,
              overflow: KhmerTextOverflow.ellipsis,
              style: const pw.TextStyle(fontSize: 12))),
    ]),
  ));
  final output =
      File(args.isEmpty ? 'build/khmer-typography-preview.pdf' : args.first);
  await output.parent.create(recursive: true);
  await output.writeAsBytes(await doc.save());
}
