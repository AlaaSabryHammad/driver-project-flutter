import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import '../models/driver_model.dart';
import '../models/work_record_model.dart';

class ExportService {
  // ==================== PDF Export ====================

  /// Export drivers list to PDF
  static Future<void> exportDriversToPDF(List<Driver> drivers) async {
    final pdf = pw.Document();

    // Load Arabic font
    final arabicFont = await PdfGoogleFonts.cairoRegular();
    final arabicBoldFont = await PdfGoogleFonts.cairoBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: arabicFont, bold: arabicBoldFont),
        build: (context) => [
          // Header
          pw.Header(
            level: 0,
            child: pw.Text(
              'قائمة السائقين',
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
              textDirection: pw.TextDirection.rtl,
            ),
          ),
          pw.SizedBox(height: 20),

          // Date
          pw.Text(
            'تاريخ التقرير: ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 12),
            textDirection: pw.TextDirection.rtl,
          ),
          pw.SizedBox(height: 10),

          // Statistics
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey200,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'إجمالي السائقين',
                  drivers.length.toString(),
                  arabicBoldFont,
                ),
                _buildStatItem(
                  'السائقون النشطون',
                  drivers.where((d) => d.status == 'active').length.toString(),
                  arabicBoldFont,
                ),
                _buildStatItem(
                  'السائقون غير النشطين',
                  drivers
                      .where((d) => d.status == 'inactive')
                      .length
                      .toString(),
                  arabicBoldFont,
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Table
          pw.TableHelper.fromTextArray(
            context: context,
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 12,
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellAlignment: pw.Alignment.centerRight,
            cellAlignments: {
              0: pw.Alignment.centerRight,
              1: pw.Alignment.centerRight,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.center,
            },
            headers: ['الحالة', 'رقم المركبة', 'رقم الهاتف', 'الاسم', '#'],
            data: List.generate(drivers.length, (index) {
              final driver = drivers[index];
              return [
                driver.status == 'active' ? 'نشط' : 'غير نشط',
                driver.vehicleNumber,
                driver.phone,
                driver.name,
                (index + 1).toString(),
              ];
            }),
            cellHeight: 30,
          ),
        ],
      ),
    );

    // Print or save
    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'drivers_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf',
    );
  }

  /// Export work records to PDF
  static Future<void> exportWorkRecordsToPDF(
    List<WorkRecord> records,
    String driverName,
  ) async {
    final pdf = pw.Document();

    final arabicFont = await PdfGoogleFonts.cairoRegular();
    final arabicBoldFont = await PdfGoogleFonts.cairoBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: arabicFont, bold: arabicBoldFont),
        build: (context) => [
          // Header
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'سجلات العمل',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textDirection: pw.TextDirection.rtl,
                ),
                pw.SizedBox(height: 5),
                pw.Text(
                  'السائق: $driverName',
                  style: const pw.TextStyle(fontSize: 14),
                  textDirection: pw.TextDirection.rtl,
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Date
          pw.Text(
            'تاريخ التقرير: ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 12),
            textDirection: pw.TextDirection.rtl,
          ),
          pw.SizedBox(height: 20),

          // Table
          pw.TableHelper.fromTextArray(
            context: context,
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 12,
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellAlignment: pw.Alignment.centerRight,
            headers: ['ساعات العمل الإضافي', 'الوجبات', 'التاريخ', '#'],
            data: List.generate(records.length, (index) {
              final record = records[index];
              return [
                '${record.overtimeHours} ساعة',
                record.hasBreakfast && record.hasLunch
                    ? 'إفطار وغداء'
                    : record.hasBreakfast
                    ? 'إفطار'
                    : record.hasLunch
                    ? 'غداء'
                    : '-',
                DateFormat('yyyy-MM-dd').format(record.date),
                (index + 1).toString(),
              ];
            }),
            cellHeight: 30,
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name:
          'work_records_${driverName}_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf',
    );
  }

  // Helper method for PDF statistics
  static pw.Widget _buildStatItem(String label, String value, pw.Font font) {
    return pw.Column(
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
            font: font,
          ),
          textDirection: pw.TextDirection.rtl,
        ),
        pw.SizedBox(height: 5),
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 12),
          textDirection: pw.TextDirection.rtl,
        ),
      ],
    );
  }

  // ==================== Excel Export ====================

  /// Export drivers list to Excel
  static Future<File> exportDriversToExcel(List<Driver> drivers) async {
    var excel = Excel.createExcel();
    Sheet sheet = excel['السائقين'];

    // Set RTL direction
    sheet.isRTL = true;

    // Add header row with styling
    List<String> headers = [
      '#',
      'الاسم',
      'رقم الهاتف',
      'رقم المركبة',
      'الحالة',
      'الراتب الأساسي',
      'تاريخ الإضافة',
    ];

    for (var i = 0; i < headers.length; i++) {
      var cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#F5F5F5'),
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
    }

    // Add data rows
    for (var i = 0; i < drivers.length; i++) {
      final driver = drivers[i];
      List<dynamic> row = [
        (i + 1).toString(),
        driver.name,
        driver.phone,
        driver.vehicleNumber,
        driver.status == 'active' ? 'نشط' : 'غير نشط',
        driver.basicSalary,
        DateFormat('yyyy-MM-dd').format(driver.createdAt),
      ];

      for (var j = 0; j < row.length; j++) {
        var cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: j, rowIndex: i + 1),
        );
        cell.value = TextCellValue(row[j].toString());
        cell.cellStyle = CellStyle(
          horizontalAlign: HorizontalAlign.Center,
          verticalAlign: VerticalAlign.Center,
        );
      }
    }

    // Auto-fit columns
    for (var i = 0; i < headers.length; i++) {
      sheet.setColumnWidth(i, 20);
    }

    // Save file
    var fileBytes = excel.save();
    final directory = Directory.systemTemp;
    final file = File(
      '${directory.path}/drivers_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.xlsx',
    );

    if (fileBytes != null) {
      await file.writeAsBytes(fileBytes);
    }

    return file;
  }

  /// Export work records to Excel
  static Future<File> exportWorkRecordsToExcel(
    List<WorkRecord> records,
    String driverName,
  ) async {
    var excel = Excel.createExcel();
    Sheet sheet = excel['سجلات العمل'];

    sheet.isRTL = true;

    // Add header row
    List<String> headers = ['#', 'التاريخ', 'ساعات إضافية', 'إفطار', 'غداء'];

    for (var i = 0; i < headers.length; i++) {
      var cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#F5F5F5'),
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
    }

    // Add data rows
    for (var i = 0; i < records.length; i++) {
      final record = records[i];
      List<String> row = [
        (i + 1).toString(),
        DateFormat('yyyy-MM-dd').format(record.date),
        '${record.overtimeHours}',
        record.hasBreakfast ? 'نعم' : 'لا',
        record.hasLunch ? 'نعم' : 'لا',
      ];

      for (var j = 0; j < row.length; j++) {
        var cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: j, rowIndex: i + 1),
        );
        cell.value = TextCellValue(row[j]);
        cell.cellStyle = CellStyle(
          horizontalAlign: HorizontalAlign.Center,
          verticalAlign: VerticalAlign.Center,
        );
      }
    }

    // Auto-fit columns
    sheet.setColumnWidth(0, 10);
    sheet.setColumnWidth(1, 15);
    sheet.setColumnWidth(2, 20);
    sheet.setColumnWidth(3, 15);
    sheet.setColumnWidth(4, 15);

    // Save file
    var fileBytes = excel.save();
    final directory = Directory.systemTemp;
    final file = File(
      '${directory.path}/work_records_${driverName}_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.xlsx',
    );

    if (fileBytes != null) {
      await file.writeAsBytes(fileBytes);
    }

    return file;
  }

  // Helper method to get basic work record description
  static String _getWorkRecordDescription(WorkRecord record) {
    String desc = 'ساعات إضافية: ${record.overtimeHours}';
    if (record.hasBreakfast || record.hasLunch) {
      desc += ' | وجبات: ';
      if (record.hasBreakfast) desc += 'إفطار ';
      if (record.hasLunch) desc += 'غداء';
    }
    return desc;
  }
}
