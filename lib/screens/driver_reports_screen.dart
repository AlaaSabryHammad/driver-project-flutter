import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/theme/app_theme.dart';
import '../models/driver_model.dart';
import '../models/work_record_model.dart';
import '../services/firebase_service.dart';

class DriverReportsScreen extends StatefulWidget {
  final Driver driver;

  const DriverReportsScreen({super.key, required this.driver});

  @override
  State<DriverReportsScreen> createState() => _DriverReportsScreenState();
}

class _DriverReportsScreenState extends State<DriverReportsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  DateTime? _startDate;
  DateTime? _endDate;
  bool _showDateFilter = false;

  @override
  void initState() {
    super.initState();
    // Set default date range to current month
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month + 1, 0);
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: DateTimeRange(
        start: _startDate ?? DateTime.now(),
        end: _endDate ?? DateTime.now(),
      ),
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
    }
  }

  Future<void> _generatePDF(List<WorkRecord> records) async {
    final pdf = pw.Document();

    // Calculate totals for statistics summary
    double totalOvertimeHours = 0;
    int totalBreakfast = 0;
    int totalLunch = 0;

    for (var record in records) {
      totalOvertimeHours += record.overtimeHours;
      if (record.hasBreakfast) totalBreakfast++;
      if (record.hasLunch) totalLunch++;
    }

    // Financial Calculations
    const double breakfastPrice = 5.0;
    const double lunchPrice = 15.0;

    // Calculate Overtime Rate: (Basic Salary / 26) / 10
    double overtimeRate = 0.0;
    if (widget.driver.basicSalary > 0) {
      overtimeRate = (widget.driver.basicSalary / 26) / 10;
    }

    double totalOvertimeCost = totalOvertimeHours * overtimeRate;
    double totalMealsCost =
        (totalBreakfast * breakfastPrice) + (totalLunch * lunchPrice);
    double totalDue = totalOvertimeCost + totalMealsCost;

    // Load Arabic Font
    final font = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        build: (pw.Context context) {
          return [
            // Header
            pw.Container(
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: PdfColors.indigo,
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'تقرير مستحقات السائق',
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        'تاريخ التقرير: ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
                        style: const pw.TextStyle(
                          fontSize: 12,
                          color: PdfColors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Driver Info Box
            pw.Container(
              padding: const pw.EdgeInsets.all(15),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(8),
                color: PdfColors.grey50,
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Column(
                    children: [
                      pw.Text(
                        'السائق',
                        style: const pw.TextStyle(color: PdfColors.grey700),
                      ),
                      pw.Text(
                        widget.driver.name,
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text(
                        'رقم الهاتف',
                        style: const pw.TextStyle(color: PdfColors.grey700),
                      ),
                      pw.Text(
                        widget.driver.phone,
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text(
                        'المركبة',
                        style: const pw.TextStyle(color: PdfColors.grey700),
                      ),
                      pw.Text(
                        widget.driver.vehicleNumber,
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text(
                        'الراتب الأساسي',
                        style: const pw.TextStyle(color: PdfColors.grey700),
                      ),
                      pw.Text(
                        widget.driver.basicSalary.toString(),
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 15),

            // Statistics Summary Box - Compact Version
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: pw.BoxDecoration(
                gradient: const pw.LinearGradient(
                  colors: [PdfColors.indigo, PdfColors.indigo700],
                ),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                children: [
                  _buildPdfStatItem('ساعات', '$totalOvertimeHours', font),
                  pw.Container(
                    width: 1,
                    height: 30,
                    color: const PdfColor(1, 1, 1, 0.3),
                  ),
                  _buildPdfStatItem('فطور', '$totalBreakfast', font),
                  pw.Container(
                    width: 1,
                    height: 30,
                    color: const PdfColor(1, 1, 1, 0.3),
                  ),
                  _buildPdfStatItem('غداء', '$totalLunch', font),
                  pw.Container(
                    width: 1,
                    height: 30,
                    color: const PdfColor(1, 1, 1, 0.3),
                  ),
                  _buildPdfStatItem(
                    'الإجمالي',
                    '${totalDue.toStringAsFixed(2)}',
                    font,
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 15),

            // Detailed Table
            pw.Text(
              'تفاصيل السجلات اليومية',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),

            // Records Table
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                // Header Row
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.indigo50),
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'التاريخ',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'ساعات إضافية',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'فطور',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'غذاء',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                // Data Rows
                ...records.map((record) {
                  return pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          DateFormat('yyyy-MM-dd').format(record.date),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          record.overtimeHours.toString(),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          record.hasBreakfast ? 'نعم' : '-',
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          record.hasLunch ? 'نعم' : '-',
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  // Helper function to build statistic items in PDF - Simplified with Arabic font
  pw.Widget _buildPdfStatItem(String label, String value, pw.Font font) {
    return pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(
            font: font,
            fontSize: 24,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          label,
          style: pw.TextStyle(
            font: font,
            fontSize: 11,
            color: const PdfColor(1, 1, 1, 0.8),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('تقارير ${widget.driver.name}'),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: () {
              setState(() {
                _showDateFilter = !_showDateFilter;
              });
            },
            tooltip: 'تصفية حسب التاريخ',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_showDateFilter) _buildDateFilterSection(),
          Expanded(child: _buildReportsList()),
        ],
      ),
    );
  }

  Widget _buildDateFilterSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          InkWell(
            onTap: () => _selectDateRange(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.date_range, color: Colors.grey.shade600),
                      const SizedBox(width: 8),
                      Text(
                        'من: ${DateFormat('yyyy-MM-dd').format(_startDate!)}',
                        style: TextStyle(color: Colors.grey.shade800),
                      ),
                    ],
                  ),
                  const Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
                  Text(
                    'إلى: ${DateFormat('yyyy-MM-dd').format(_endDate!)}',
                    style: TextStyle(color: Colors.grey.shade800),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportsList() {
    return StreamBuilder<List<WorkRecord>>(
      stream: _showDateFilter
          ? _firebaseService.getWorkRecordsByDateRange(
              widget.driver.id!,
              _startDate!,
              _endDate!,
            )
          : _firebaseService.getWorkRecordsForDriver(widget.driver.id!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('حدث خطأ: ${snapshot.error}'));
        }

        final records = snapshot.data ?? [];

        // Calculate totals
        double totalOvertimeHours = 0;
        int totalBreakfast = 0;
        int totalLunch = 0;

        for (var record in records) {
          totalOvertimeHours += record.overtimeHours;
          if (record.hasBreakfast) totalBreakfast++;
          if (record.hasLunch) totalLunch++;
        }

        // Financial Calculations
        const double breakfastPrice = 5.0;
        const double lunchPrice = 15.0;

        // Calculate Overtime Rate: (Basic Salary / 26) / 10
        double overtimeRate = 0.0;
        if (widget.driver.basicSalary > 0) {
          overtimeRate = (widget.driver.basicSalary / 26) / 10;
        }

        double totalOvertimeCost = totalOvertimeHours * overtimeRate;
        double totalMealsCost =
            (totalBreakfast * breakfastPrice) + (totalLunch * lunchPrice);
        double totalDue = totalOvertimeCost + totalMealsCost;

        if (records.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(48.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.insert_chart_outlined,
                    size: 64,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'لا توجد بيانات للعرض',
                    style: TextStyle(fontSize: 18, color: Colors.grey.shade400),
                  ),
                ],
              ),
            ),
          );
        }

        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Summary Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryPink, Color(0xFF4338CA)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryPink.withValues(alpha: 0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'ملخص الإحصائيات',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSummaryItem(
                              'ساعات',
                              '$totalOvertimeHours',
                              Icons.access_time,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 35,
                            color: Colors.white24,
                          ),
                          Expanded(
                            child: _buildSummaryItem(
                              'فطور',
                              '$totalBreakfast',
                              Icons.free_breakfast,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 35,
                            color: Colors.white24,
                          ),
                          Expanded(
                            child: _buildSummaryItem(
                              'غداء',
                              '$totalLunch',
                              Icons.lunch_dining,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 35,
                            color: Colors.white24,
                          ),
                          Expanded(
                            child: _buildSummaryItem(
                              'المستحق',
                              totalDue.toStringAsFixed(0),
                              Icons.attach_money,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Print Button
                SizedBox(
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () => _generatePDF(records),
                    icon: const Icon(Icons.print_outlined, size: 22),
                    label: const Text('طباعة التقرير'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryPink,
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.primaryPink),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Details Header
                const Text(
                  'تفاصيل العمليات',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),

                // Records List
                ...records.map((record) => _buildRecordCard(record)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white70, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.white70),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildRecordCard(WorkRecord record) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Text(
                  DateFormat('dd').format(record.date),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  DateFormat('MMM').format(record.date),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (record.overtimeHours > 0)
                  Text(
                    '${record.overtimeHours} ساعات إضافية',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                if (record.overtimeHours == 0)
                  Text(
                    'يوم عمل عادي',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (record.hasBreakfast)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          '• فطور',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                    if (record.hasLunch)
                      Text(
                        '• غذاء',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
