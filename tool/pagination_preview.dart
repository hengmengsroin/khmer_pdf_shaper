import 'dart:io';
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> main(List<String> args) async {
  final doc = pw.Document();
  final text = List.generate(80,
          (i) => 'ROW${(i + 1).toString().padLeft(3, '0')} កម្ពុជា គ្រែ សួស្តី')
      .join('\n');
  doc.addPage(pw.MultiPage(
    pageFormat: const PdfPageFormat(280, 260),
    margin: const pw.EdgeInsets.all(16),
    header: (c) => pw.Text('HEADER ${c.pageNumber}'),
    footer: (c) => pw.Text('FOOTER ${c.pageNumber}'),
    maxPages: 30,
    build: (_) => [
      pw.Text('BEFORE'),
      pw.SizedBox(height: 160),
      KhmerText(text,
          spanPages: true,
          style:
              const pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
      pw.Text('AFTER'),
    ],
  ));
  final bytes = await doc.save();
  final output =
      File(args.isEmpty ? 'build/khmer-pagination-preview.pdf' : args.first);
  await output.parent.create(recursive: true);
  await output.writeAsBytes(bytes);
  print(
      'Generated ${doc.document.pdfPageList.pages.length} pages (${bytes.length} bytes).');
}
