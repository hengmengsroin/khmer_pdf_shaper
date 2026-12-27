import 'dart:io';
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> main(List<String> args) async {
  final doc = pw.Document();
  doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a5,
      build: (_) =>
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            KhmerText('វិក្កយបត្រ សួស្តី កម្ពុជា',
                khmerFontFamily: KhmerFontFamily.siemreap,
                style: const pw.TextStyle(fontSize: 20)),
            KhmerText('Invoice 123 សួស្តី 15.00 រៀល',
                khmerFontFamily: KhmerFontFamily.siemreap),
            KhmerText('ខ្ញុំ អរគុណ ព្រះរាជាណាចក្រកម្ពុជា ការលក់ទំនិញ',
                khmerFontFamily: KhmerFontFamily.siemreap,
                textAlign: pw.TextAlign.justify),
            KhmerText('សូមអរគុណ',
                khmerFontFamily: KhmerFontFamily.siemreap,
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            KhmerText('អរគុណ',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            KhmerText('វិក្កយបត្រ សួស្តី កម្ពុជា'),
          ])));
  doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a5,
      build: (_) => [
            KhmerText(List.filled(120, 'កម្ពុជា សួស្តី 123').join(' '),
                khmerFontFamily: KhmerFontFamily.siemreap, spanPages: true),
            pw.Container(
                width: 80,
                child: KhmerText('កម្ពុជា សួស្តី 123 លេខទូរស័ព្ទ',
                    khmerFontFamily: KhmerFontFamily.siemreap,
                    maxLines: 1,
                    overflow: KhmerTextOverflow.ellipsis)),
          ]));
  await File(args.first).writeAsBytes(await doc.save());
}
