import 'dart:io';
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> main(List<String> args) async {
  final doc = pw.Document();
  doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(28),
      build: (_) =>
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('KHMER PDF SHAPER',
                style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.teal800)),
            pw.SizedBox(height: 12),
            KhmerText('វិក្កយបត្រ Invoice 1042',
                style: const pw.TextStyle(
                    fontSize: 23, fontWeight: pw.FontWeight.bold)),
            pw.Divider(color: PdfColors.grey400),
            pw.SizedBox(height: 12),
            pw.Text('REGULAR 18 PT',
                style:
                    const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            KhmerText('ភាសាខ្មែរ សួស្តី កម្ពុជា',
                style: const pw.TextStyle(fontSize: 18)),
            pw.SizedBox(height: 14),
            pw.Text('BOLD 18 PT',
                style:
                    const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            KhmerText('ភាសាខ្មែរ សួស្តី កម្ពុជា',
                style: const pw.TextStyle(
                    fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(1)
                },
                children: [
                  pw.TableRow(
                      decoration:
                          const pw.BoxDecoration(color: PdfColors.teal50),
                      children: [
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: KhmerText('ឈ្មោះទំនិញ',
                                style: const pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold))),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: KhmerText('តម្លៃ USD',
                                style: const pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold))),
                      ]),
                  pw.TableRow(children: [
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: KhmerText('ផលិតផល ABC កម្ពុជា',
                            style: const pw.TextStyle(fontSize: 11))),
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: KhmerText('12.3456',
                            style: const pw.TextStyle(fontSize: 11))),
                  ]),
                ]),
            pw.SizedBox(height: 14),
            KhmerText('សរុប Total 12.3456 USD',
                style: const pw.TextStyle(
                    fontSize: 15, fontWeight: pw.FontWeight.bold)),
          ])));
  doc.addPage(pw.Page(
      build: (_) => pw.Column(children: [
            KhmerText('គ្រែ ខ្ញុំ កម្ពុជា',
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            KhmerText('សួស្តី កម្ពុជា',
                style: const pw.TextStyle(fontWeight: pw.FontWeight.normal)),
          ])));
  final output =
      File(args.isEmpty ? 'build/khmer-bold-preview.pdf' : args.first);
  await output.parent.create(recursive: true);
  await output.writeAsBytes(await doc.save());
}
