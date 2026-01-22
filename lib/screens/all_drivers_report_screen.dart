import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/theme/app_theme.dart';
import '../models/driver_model.dart';
import '../models/work_record_model.dart';
import '../services/firebase_service.dart';
import 'driver_reports_screen.dart';

class AllDriversReportScreen extends StatefulWidget {
  const AllDriversReportScreen({super.key});

  @override
  State<AllDriversReportScreen> createState() => _AllDriversReportScreenState();
}

class _AllDriversReportScreenState extends State<AllDriversReportScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  bool _isLoading = true;
  List<Driver> _drivers = [];
  Map<String, List<WorkRecord>> _driverRecords = {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month + 1, 0);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final driversSnapshot = await _firebaseService.getDriversStream().first;
      _drivers = driversSnapshot.where((d) => d.status == 'active').toList();
      final recordsSnapshot = await _firebaseService.getAllWorkRecords().first;

      _driverRecords = {};
      for (var driver in _drivers) {
        final driverRecs = recordsSnapshot.where((r) {
          if (r.driverId != driver.id) return false;
          final date = r.date;
          return date.isAfter(_startDate.subtract(const Duration(days: 1))) &&
              date.isBefore(_endDate.add(const Duration(days: 1)));
        }).toList();

        _driverRecords[driver.id!] = driverRecs;
      }
    } catch (e) {
      debugPrint('Error loading report data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryPink,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _loadData();
    }
  }

  Future<void> _generatePDF() async {
    // Check if there are drivers
    if (_drivers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يوجد سائقين لإنشاء التقرير')),
      );
      return;
    }

    final pdf = pw.Document();
    final font = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();

    // Load Logo
    final logoImage = await imageFromAssetBundle('assets/logo.jpg');

    // Prepare table data
    final List<List<String>> tableData = [
      // Header row - REVERSED (Total first, Name last)
      [
        'الإجمالي',
        'قيمة الساعات الاضافي',
        'عدد الساعات',
        'قيمة الغداء',
        'عدد ايام الغداء',
        'قيمة الفطار',
        'عدد ايام الفطار',
        'الأيام',
        'الراتب',
        'الاسم',
      ],
    ];

    // Data rows
    for (var driver in _drivers) {
      final records = _driverRecords[driver.id] ?? [];

      double totalOvertimeHours = 0;
      int totalBreakfast = 0;
      int totalLunch = 0;
      int totalDays = records.length;

      for (var record in records) {
        totalOvertimeHours += record.overtimeHours;
        if (record.hasBreakfast) totalBreakfast++;
        if (record.hasLunch) totalLunch++;
      }

      const double breakfastPrice = 5.0;
      const double lunchPrice = 15.0;
      double overtimeRate = 0.0;
      if (driver.basicSalary > 0) {
        overtimeRate = (driver.basicSalary / 26) / 10;
      }

      double totalOvertimeCost = totalOvertimeHours * overtimeRate;
      double totalBreakfastCost = totalBreakfast * breakfastPrice;
      double totalLunchCost = totalLunch * lunchPrice;
      double totalDue = totalOvertimeCost + totalBreakfastCost + totalLunchCost;

      tableData.add([
        // REVERSED: Total first, Name last
        totalDue.toStringAsFixed(2),
        totalOvertimeCost.toStringAsFixed(2),
        totalOvertimeHours.toString(),
        totalLunchCost.toStringAsFixed(0),
        totalLunch.toString(),
        totalBreakfastCost.toStringAsFixed(0),
        totalBreakfast.toString(),
        totalDays.toString(),
        driver.basicSalary.toStringAsFixed(0),
        driver.name,
      ]);
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(15),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        header: (pw.Context context) {
          return pw.Column(
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'تقرير شامل لجميع السائقين',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.indigo,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'الفترة: ${DateFormat('yyyy-MM-dd').format(_startDate)} - ${DateFormat('yyyy-MM-dd').format(_endDate)}',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  pw.Container(
                    height: 40,
                    width: 40,
                    child: pw.Image(logoImage),
                  ),
                ],
              ),
              pw.SizedBox(height: 16),
            ],
          );
        },
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.centerLeft,
            margin: const pw.EdgeInsets.only(top: 10),
            child: pw.Text(
              'صفحة ${context.pageNumber} من ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
            ),
          );
        },
        build: (pw.Context context) {
          return [
            pw.TableHelper.fromTextArray(
              context: context,
              data: tableData,
              border: pw.TableBorder.all(
                color: PdfColors.grey400,
                width: 1,
              ),
              headerStyle: pw.TextStyle(
                font: fontBold,
                fontSize: 8,
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.indigo,
              ),
              cellStyle: pw.TextStyle(
                font: font,
                fontSize: 7,
                color: PdfColors.black,
              ),
              cellAlignment: pw.Alignment.center,
              headerAlignment: pw.Alignment.center,
              cellPadding: const pw.EdgeInsets.all(3),
              headerPadding: const pw.EdgeInsets.all(4),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.0), // الإجمالي
                1: const pw.FlexColumnWidth(1.0), // ق.إضافي
                2: const pw.FlexColumnWidth(0.8), // إضافي
                3: const pw.FlexColumnWidth(0.9), // ق.غداء
                4: const pw.FlexColumnWidth(0.8), // غداء
                5: const pw.FlexColumnWidth(0.9), // ق.فطور
                6: const pw.FlexColumnWidth(0.8), // فطور
                7: const pw.FlexColumnWidth(0.8), // الأيام
                8: const pw.FlexColumnWidth(1.0), // الراتب
                9: const pw.FlexColumnWidth(2.0), // الاسم
              },
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير شامل للسائقين'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: (_drivers.isEmpty || _isLoading) ? null : _generatePDF,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.grey.shade100,
                  child: InkWell(
                    onTap: () => _selectDateRange(context),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.date_range),
                          const SizedBox(width: 8),
                          Text(
                            '${DateFormat('yyyy-MM-dd').format(_startDate)} - ${DateFormat('yyyy-MM-dd').format(_endDate)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          const Icon(Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          AppColors.primaryPink.withValues(alpha: 0.1),
                        ),
                        columns: const [
                          DataColumn(label: Text('الاسم')),
                          DataColumn(label: Text('الراتب')),
                          DataColumn(label: Text('الأيام')),
                          DataColumn(label: Text('فطور')),
                          DataColumn(label: Text('ق.فطور')),
                          DataColumn(label: Text('غداء')),
                          DataColumn(label: Text('ق.غداء')),
                          DataColumn(label: Text('إضافي')),
                          DataColumn(label: Text('ق.إضافي')),
                          DataColumn(label: Text('الإجمالي')),
                        ],
                        rows: _drivers.map((driver) {
                          final records = _driverRecords[driver.id] ?? [];

                          double totalOvertimeHours = 0;
                          int totalBreakfast = 0;
                          int totalLunch = 0;
                          int totalDays = records.length;

                          for (var record in records) {
                            totalOvertimeHours += record.overtimeHours;
                            if (record.hasBreakfast) totalBreakfast++;
                            if (record.hasLunch) totalLunch++;
                          }

                          // Calculations
                          const double breakfastPrice = 5.0;
                          const double lunchPrice = 15.0;
                          double overtimeRate = 0.0;
                          if (driver.basicSalary > 0) {
                            overtimeRate = (driver.basicSalary / 26) / 10;
                          }
                          double totalOvertimeCost =
                              totalOvertimeHours * overtimeRate;
                          double totalBreakfastCost =
                              totalBreakfast * breakfastPrice;
                          double totalLunchCost = totalLunch * lunchPrice;
                          double totalDue =
                              totalOvertimeCost +
                              totalBreakfastCost +
                              totalLunchCost;

                          return DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  driver.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(
                                      0xFF4F46E5,
                                    ), // Indigo color to show it's clickable
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          DriverReportsScreen(driver: driver),
                                    ),
                                  );
                                },
                              ),
                              DataCell(
                                Text(driver.basicSalary.toStringAsFixed(0)),
                              ),
                              DataCell(Text(totalDays.toString())),
                              DataCell(Text(totalBreakfast.toString())),
                              DataCell(
                                Text(totalBreakfastCost.toStringAsFixed(0)),
                              ),
                              DataCell(Text(totalLunch.toString())),
                              DataCell(Text(totalLunchCost.toStringAsFixed(0))),
                              DataCell(Text(totalOvertimeHours.toString())),
                              DataCell(
                                Text(totalOvertimeCost.toStringAsFixed(2)),
                              ),
                              DataCell(
                                Text(
                                  totalDue.toStringAsFixed(2),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
