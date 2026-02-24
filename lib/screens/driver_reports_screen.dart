import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/theme/app_theme.dart';
import '../models/driver_model.dart';
import '../models/work_record_model.dart';
import '../models/deduction_model.dart';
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
  
  bool _isLoading = true;
  List<WorkRecord> _records = [];
  List<Deduction> _deductions = [];

  @override
  void initState() {
    super.initState();
    // Set default date range to current month
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month + 1, 0);
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    
    try {
      final start = _startDate ?? DateTime(2020);
      final end = _endDate ?? DateTime(2030);

      // Fetch both in parallel
      final results = await Future.wait([
        _firebaseService.getWorkRecordsByDateRange(widget.driver.id!, start, end).first,
        _firebaseService.getDeductionsByDateRange(widget.driver.id!, start, end).first,
      ]);

      if (mounted) {
        setState(() {
          _records = results[0] as List<WorkRecord>;
          _deductions = results[1] as List<Deduction>;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading driver reports: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحميل البيانات: $e')),
        );
      }
    }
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
      _loadData(); // Reload data when date range changes
    }
  }

  // Generate PDF and other methods...

  Future<void> _generatePDF(
    List<WorkRecord> records,
    List<Deduction> deductions,
    double totalDeductions,
    double netPayable,
  ) async {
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
    double totalAdditions = totalOvertimeCost + totalMealsCost;

    // Load Arabic Font
    final font = await PdfGoogleFonts.amiriRegular();
    final fontBold = await PdfGoogleFonts.amiriBold();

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
                  _buildPdfStatItem('الإضافي', totalAdditions.toStringAsFixed(2), font),
                  pw.Container(
                    width: 1,
                    height: 30,
                    color: const PdfColor(1, 1, 1, 0.3),
                  ),
                  _buildPdfStatItem('الاستقطاعات', totalDeductions.toStringAsFixed(2), font),
                  pw.Container(
                    width: 1,
                    height: 30,
                    color: const PdfColor(1, 1, 1, 0.3),
                  ),
                  _buildPdfStatItem('صافي المستحق', netPayable.toStringAsFixed(2), font),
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

            // Deductions Table
            if (deductions.isNotEmpty) ...[
              pw.SizedBox(height: 20),
              pw.Text(
                'الاستقطاعات',
                style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  // Header Row
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.orange50),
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
                          'النوع',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'المبلغ',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  // Data Rows
                  ...deductions.map((deduction) {
                    return pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            DateFormat('yyyy-MM-dd').format(deduction.date),
                            textAlign: pw.TextAlign.center,
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            deduction.type,
                            textAlign: pw.TextAlign.center,
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            deduction.amount.toStringAsFixed(2),
                            textAlign: pw.TextAlign.center,
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ],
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
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.primaryPink),
            SizedBox(height: 16),
            Text('جاري تحميل التقارير...'),
          ],
        ),
      );
    }

    final records = _records;
    final deductions = _deductions;

    // Calculate totals
    double totalOvertimeHours = 0;
    int totalBreakfast = 0;
    int totalLunch = 0;

    for (var record in records) {
      totalOvertimeHours += record.overtimeHours;
      if (record.hasBreakfast) totalBreakfast++;
      if (record.hasLunch) totalLunch++;
    }

    // Calculate total deductions
    double totalDeductions = 0;
    for (var deduction in deductions) {
      totalDeductions += deduction.amount;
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
    double totalMealsCost = (totalBreakfast * breakfastPrice) + (totalLunch * lunchPrice);
    double totalAdditions = totalOvertimeCost + totalMealsCost;

    // إجمالي المستحق صرفه = الراتب + الإضافي - الاستقطاعات
    double netPayable = widget.driver.basicSalary + totalAdditions - totalDeductions;

    if (records.isEmpty && deductions.isEmpty) {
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
                          'الإضافي',
                          totalAdditions.toStringAsFixed(0),
                          Icons.add_circle_outline,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryItem(
                          'الاستقطاعات',
                          totalDeductions.toStringAsFixed(0),
                          Icons.remove_circle_outline,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 35,
                        color: Colors.white24,
                      ),
                      Expanded(
                        flex: 2,
                        child: _buildSummaryItem(
                          'صافي المستحق',
                          netPayable.toStringAsFixed(0),
                          Icons.account_balance_wallet,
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
                onPressed: () => _generatePDF(records, deductions, totalDeductions, netPayable),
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

            // Deductions Section
            if (deductions.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  const Icon(
                    Icons.remove_circle_outline,
                    color: Color(0xFFFF5722),
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'الاستقطاعات',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...deductions.map((deduction) => _buildDeductionCard(deduction)),
            ],
          ],
        ),
      ),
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
          // Action Buttons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _showViewDialog(record),
                icon: const Icon(Icons.visibility_outlined),
                iconSize: 20,
                color: Colors.blue,
                tooltip: 'عرض',
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
              IconButton(
                onPressed: () => _showEditDialog(record),
                icon: const Icon(Icons.edit_outlined),
                iconSize: 20,
                color: Colors.orange,
                tooltip: 'تعديل',
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
              IconButton(
                onPressed: () => _showDeleteDialog(record),
                icon: const Icon(Icons.delete_outlined),
                iconSize: 20,
                color: Colors.red,
                tooltip: 'حذف',
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeductionCard(Deduction deduction) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFF5722).withValues(alpha: 0.2)),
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
              color: const Color(0xFFFF5722).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFF5722).withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Text(
                  DateFormat('dd').format(deduction.date),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFFFF5722),
                  ),
                ),
                Text(
                  DateFormat('MMM').format(deduction.date),
                  style: const TextStyle(fontSize: 12, color: Color(0xFFFF5722)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deduction.type,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${deduction.amount.toStringAsFixed(2)} ريال',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFF5722),
                  ),
                ),
              ],
            ),
          ),
          // Action Buttons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _showEditDeductionDialog(deduction),
                icon: const Icon(Icons.edit_outlined),
                iconSize: 20,
                color: Colors.orange,
                tooltip: 'تعديل',
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
              IconButton(
                onPressed: () => _showDeleteDeductionDialog(deduction),
                icon: const Icon(Icons.delete_outlined),
                iconSize: 20,
                color: Colors.red,
                tooltip: 'حذف',
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEditDeductionDialog(Deduction deduction) {
    final amountController = TextEditingController(text: deduction.amount.toString());
    final typeController = TextEditingController(text: deduction.type);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.edit, color: Colors.orange),
            const SizedBox(width: 8),
            const Text('تعديل الاستقطاع'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, size: 20),
                  const SizedBox(width: 8),
                  Text(DateFormat('yyyy-MM-dd').format(deduction.date)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'قيمة الاستقطاع',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.attach_money),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: typeController,
              decoration: InputDecoration(
                labelText: 'نوع الاستقطاع',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.category_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              final amount = double.tryParse(amountController.text.trim());
              if (amount == null || amount <= 0 || typeController.text.isEmpty) {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('يرجى ملء جميع الحقول بشكل صحيح'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              final updatedDeduction = deduction.copyWith(
                amount: amount,
                type: typeController.text.trim(),
              );
              try {
                await _firebaseService.updateDeduction(deduction.id!, updatedDeduction);
                navigator.pop();
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('تم تحديث الاستقطاع بنجاح'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text('حدث خطأ: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDeductionDialog(Deduction deduction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning, color: Colors.red),
            const SizedBox(width: 8),
            const Text('تأكيد الحذف'),
          ],
        ),
        content: Text(
          'هل أنت متأكد من حذف استقطاع "${deduction.type}" بقيمة ${deduction.amount.toStringAsFixed(2)}؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              try {
                await _firebaseService.deleteDeduction(deduction.id!);
                navigator.pop();
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('تم حذف الاستقطاع بنجاح'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text('حدث خطأ: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  void _showViewDialog(WorkRecord record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.visibility, color: Colors.blue),
            const SizedBox(width: 8),
            const Text('تفاصيل السجل'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('التاريخ', DateFormat('yyyy-MM-dd').format(record.date)),
            _buildDetailRow('ساعات إضافية', '${record.overtimeHours}'),
            _buildDetailRow('فطور', record.hasBreakfast ? 'نعم' : 'لا'),
            _buildDetailRow('غداء', record.hasLunch ? 'نعم' : 'لا'),
            _buildDetailRow('تاريخ الإنشاء', DateFormat('yyyy-MM-dd HH:mm').format(record.createdAt)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  void _showEditDialog(WorkRecord record) {
    double overtimeHours = record.overtimeHours;
    bool hasBreakfast = record.hasBreakfast;
    bool hasLunch = record.hasLunch;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.edit, color: Colors.orange),
              const SizedBox(width: 8),
              const Text('تعديل السجل'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Date display (read-only)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 20),
                    const SizedBox(width: 8),
                    Text(DateFormat('yyyy-MM-dd').format(record.date)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Overtime hours
              TextFormField(
                initialValue: overtimeHours.toString(),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'ساعات إضافية',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  prefixIcon: const Icon(Icons.access_time),
                ),
                onChanged: (value) {
                  overtimeHours = double.tryParse(value) ?? 0;
                },
              ),
              const SizedBox(height: 16),
              // Breakfast checkbox
              CheckboxListTile(
                title: const Text('فطور'),
                value: hasBreakfast,
                onChanged: (value) {
                  setDialogState(() {
                    hasBreakfast = value ?? false;
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              // Lunch checkbox
              CheckboxListTile(
                title: const Text('غداء'),
                value: hasLunch,
                onChanged: (value) {
                  setDialogState(() {
                    hasLunch = value ?? false;
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                final navigator = Navigator.of(context);
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                final updatedRecord = record.copyWith(
                  overtimeHours: overtimeHours,
                  hasBreakfast: hasBreakfast,
                  hasLunch: hasLunch,
                );
                try {
                  await _firebaseService.updateWorkRecord(record.id!, updatedRecord);
                  navigator.pop();
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('تم تحديث السجل بنجاح'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text('حدث خطأ: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(WorkRecord record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning, color: Colors.red),
            const SizedBox(width: 8),
            const Text('تأكيد الحذف'),
          ],
        ),
        content: Text(
          'هل أنت متأكد من حذف سجل يوم ${DateFormat('yyyy-MM-dd').format(record.date)}؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              try {
                await _firebaseService.deleteWorkRecord(record.id!);
                navigator.pop();
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('تم حذف السجل بنجاح'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text('حدث خطأ: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }
}
