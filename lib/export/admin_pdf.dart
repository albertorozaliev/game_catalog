import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'admin_report.dart';
import 'pdf_download.dart';

Future<Uint8List> buildAdminPdf(AdminReport report) async {
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
  );
  final document = pw.Document(
    title: report.title,
    author: 'Каталог компьютерных игр',
    creator: 'Game Catalog',
    compress: true,
  );
  final date = report.createdAt;
  String two(int value) => '$value'.padLeft(2, '0');
  final timestamp =
      '${two(date.day)}.${two(date.month)}.${date.year} '
      '${two(date.hour)}:${two(date.minute)}';
  const purple = PdfColor.fromInt(0xff6750a4);
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      maxPages: 1000,
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      header: (_) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 12),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: purple)),
        ),
        child: pw.Text(
          'КАТАЛОГ КОМПЬЮТЕРНЫХ ИГР',
          style: const pw.TextStyle(fontSize: 10, color: purple),
        ),
      ),
      footer: (context) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 12),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              timestamp,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
            pw.Text(
              'Страница ${context.pageNumber} из ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ],
        ),
      ),
      build: (_) => [
        pw.SizedBox(height: 20),
        pw.Text(
          report.title,
          style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Дата формирования: $timestamp',
          style: const pw.TextStyle(fontSize: 10),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Количество записей: ${report.rows.length}',
          style: const pw.TextStyle(fontSize: 10),
        ),
        pw.SizedBox(height: 20),
        if (report.rows.isEmpty)
          pw.Text('Нет данных для отображения.')
        else
          pw.TableHelper.fromTextArray(
            headers: report.columns,
            data: report.rows,
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            headerDecoration: const pw.BoxDecoration(color: purple),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellPadding: const pw.EdgeInsets.all(8),
            cellAlignment: pw.Alignment.centerLeft,
            oddRowDecoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xfff5f0fa),
            ),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            columnWidths: report.columns.length == 4
                ? {
                    0: const pw.FlexColumnWidth(0.5),
                    1: const pw.FlexColumnWidth(1.5),
                    2: const pw.FlexColumnWidth(2),
                    3: const pw.FlexColumnWidth(1.3),
                  }
                : {
                    0: const pw.FlexColumnWidth(3),
                    1: const pw.FlexColumnWidth(1),
                  },
          ),
      ],
    ),
  );
  return document.save();
}

Future<void> exportAdminReport(AdminReport report) async {
  downloadPdf(await buildAdminPdf(report), report.filename);
}
