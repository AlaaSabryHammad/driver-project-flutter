import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:path_provider/path_provider.dart';
import '../core/theme/app_theme.dart';
import '../models/driver_model.dart';
import '../models/work_record_model.dart';
import '../models/deduction_model.dart';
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
  bool _hideZeroTotal = false;
  List<Driver> _drivers = [];
  Map<String, List<WorkRecord>> _driverRecords = {};
  Map<String, List<Deduction>> _driverDeductions = {};

  // Multi-select functionality
  Set<String> _selectedDriverIds = {};
  bool get _isAllSelected => _selectedDriverIds.length == _filteredDrivers.length && _filteredDrivers.isNotEmpty;

  // ألوان الصفوف المتناوبة - ألوان واضحة ومتعددة
  final List<Color> _rowColors = [
    const Color(0xFFFFFFFF), // أبيض
    const Color(0xFFE3F2FD), // أزرق فاتح
    const Color(0xFFFFF3E0), // برتقالي فاتح
    const Color(0xFFE8F5E9), // أخضر فاتح
    const Color(0xFFFCE4EC), // وردي فاتح
    const Color(0xFFF3E5F5), // بنفسجي فاتح
  ];

  // ألوان PDF
  final List<PdfColor> _pdfRowColors = [
    PdfColors.white,
    const PdfColor.fromInt(0xFFE3F2FD), // أزرق فاتح
    const PdfColor.fromInt(0xFFFFF3E0), // برتقالي فاتح
    const PdfColor.fromInt(0xFFE8F5E9), // أخضر فاتح
    const PdfColor.fromInt(0xFFFCE4EC), // وردي فاتح
    const PdfColor.fromInt(0xFFF3E5F5), // بنفسجي فاتح
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month + 1, 0);
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    
    try {
      // تحويل التواريخ لمقارنة التاريخ من بداية اليوم الأول إلى نهاية اليوم الأخير
      final startDateOnly = DateTime(_startDate.year, _startDate.month, _startDate.day, 0, 0, 0);
      final endDateOnly = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);

      // Fetch all data in parallel for better performance
      final results = await Future.wait([
        _firebaseService.getDriversStream().first,
        _firebaseService.getAllWorkRecordsByDateRange(startDateOnly, endDateOnly),
        _firebaseService.getAllDeductionsByDateRange(startDateOnly, endDateOnly),
      ]);

      final allDrivers = results[0] as List<Driver>;
      final recordsSnapshot = results[1] as List<WorkRecord>;
      final deductionsSnapshot = results[2] as List<Deduction>;

      _drivers = allDrivers.where((d) => d.status == 'active').toList();
      
      // Efficient grouping using Map
      final Map<String, List<WorkRecord>> groupedRecords = {};
      final Map<String, List<Deduction>> groupedDeductions = {};

      for (var record in recordsSnapshot) {
        if (record.driverId != null) {
          groupedRecords.putIfAbsent(record.driverId!, () => []).add(record);
        }
      }

      for (var deduction in deductionsSnapshot) {
        if (deduction.driverId != null) {
          groupedDeductions.putIfAbsent(deduction.driverId!, () => []).add(deduction);
        }
      }

      _driverRecords = groupedRecords;
      _driverDeductions = groupedDeductions;

      // Select all drivers by default after loading
      _selectedDriverIds = _filteredDrivers.map((d) => d.id!).toSet();
    } catch (e) {
      debugPrint('Error loading report data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحميل البيانات: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // حساب بيانات سائق معين
  Map<String, dynamic> _calculateDriverData(Driver driver) {
    final records = _driverRecords[driver.id] ?? [];
    final deductions = _driverDeductions[driver.id] ?? [];

    double totalOvertimeHours = 0;
    int totalBreakfast = 0;
    int totalLunch = 0;
    int totalDays = records.length;

    for (var record in records) {
      totalOvertimeHours += record.overtimeHours;
      if (record.hasBreakfast) totalBreakfast++;
      if (record.hasLunch) totalLunch++;
    }

    double totalDeductions = 0;
    for (var deduction in deductions) {
      totalDeductions += deduction.amount;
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
    double totalAdditions = totalOvertimeCost + totalBreakfastCost + totalLunchCost;
    double netPayable = driver.basicSalary + totalAdditions - totalDeductions;

    return {
      'salary': driver.basicSalary,
      'days': totalDays,
      'breakfast': totalBreakfast,
      'breakfastCost': totalBreakfastCost,
      'lunch': totalLunch,
      'lunchCost': totalLunchCost,
      'overtimeHours': totalOvertimeHours,
      'overtimeCost': totalOvertimeCost,
      'totalAdditions': totalAdditions,
      'totalDeductions': totalDeductions,
      'netPayable': netPayable,
    };
  }

  // حساب المجاميع للسائقين المحددين
  Map<String, dynamic> _calculateTotals() {
    double totalSalary = 0;
    int totalDays = 0;
    int totalBreakfast = 0;
    double totalBreakfastCost = 0;
    int totalLunch = 0;
    double totalLunchCost = 0;
    double totalOvertimeHours = 0;
    double totalOvertimeCost = 0;
    double totalAdditions = 0;
    double totalDeductions = 0;
    double totalNetPayable = 0;

    for (var driver in _selectedDrivers) {
      final data = _calculateDriverData(driver);
      totalSalary += data['salary'];
      totalDays += data['days'] as int;
      totalBreakfast += data['breakfast'] as int;
      totalBreakfastCost += data['breakfastCost'];
      totalLunch += data['lunch'] as int;
      totalLunchCost += data['lunchCost'];
      totalOvertimeHours += data['overtimeHours'];
      totalOvertimeCost += data['overtimeCost'];
      totalAdditions += data['totalAdditions'];
      totalDeductions += data['totalDeductions'];
      totalNetPayable += data['netPayable'];
    }

    return {
      'salary': totalSalary,
      'days': totalDays,
      'breakfast': totalBreakfast,
      'breakfastCost': totalBreakfastCost,
      'lunch': totalLunch,
      'lunchCost': totalLunchCost,
      'overtimeHours': totalOvertimeHours,
      'overtimeCost': totalOvertimeCost,
      'totalAdditions': totalAdditions,
      'totalDeductions': totalDeductions,
      'netPayable': totalNetPayable,
    };
  }

  // حساب صافي المستحق لسائق معين
  double _calculateDriverNetPayable(Driver driver) {
    return _calculateDriverData(driver)['netPayable'];
  }

  // الحصول على قائمة السائقين المفلترة
  List<Driver> get _filteredDrivers {
    if (!_hideZeroTotal) return _drivers;
    return _drivers.where((driver) => _calculateDriverNetPayable(driver) > 0).toList();
  }

  // الحصول على قائمة السائقين المحددين
  List<Driver> get _selectedDrivers {
    return _filteredDrivers.where((d) => _selectedDriverIds.contains(d.id)).toList();
  }

  void _toggleSelectAll() {
    setState(() {
      if (_isAllSelected) {
        _selectedDriverIds.clear();
      } else {
        _selectedDriverIds = _filteredDrivers.map((d) => d.id!).toSet();
      }
    });
  }

  void _toggleDriverSelection(String driverId) {
    setState(() {
      if (_selectedDriverIds.contains(driverId)) {
        _selectedDriverIds.remove(driverId);
      } else {
        _selectedDriverIds.add(driverId);
      }
    });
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

  // تصدير إلى Excel
  Future<void> _exportToExcel() async {
    if (_selectedDrivers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تحديد سائق واحد على الأقل')),
      );
      return;
    }

    try {
      final excel = Excel.createExcel();
      final sheet = excel['تقرير السائقين'];

      // Delete default sheet
      excel.delete('Sheet1');

      // Header style
      final headerStyle = CellStyle(
        backgroundColorHex: ExcelColor.fromHexString('#4F46E5'),
        fontColorHex: ExcelColor.white,
        bold: true,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );

      // Define colors for alternating rows
      final rowStyles = [
        CellStyle(backgroundColorHex: ExcelColor.fromHexString('#FFFFFF'), horizontalAlign: HorizontalAlign.Center),
        CellStyle(backgroundColorHex: ExcelColor.fromHexString('#E3F2FD'), horizontalAlign: HorizontalAlign.Center),
        CellStyle(backgroundColorHex: ExcelColor.fromHexString('#FFF3E0'), horizontalAlign: HorizontalAlign.Center),
        CellStyle(backgroundColorHex: ExcelColor.fromHexString('#E8F5E9'), horizontalAlign: HorizontalAlign.Center),
        CellStyle(backgroundColorHex: ExcelColor.fromHexString('#FCE4EC'), horizontalAlign: HorizontalAlign.Center),
        CellStyle(backgroundColorHex: ExcelColor.fromHexString('#F3E5F5'), horizontalAlign: HorizontalAlign.Center),
      ];

      // Totals row style
      final totalsStyle = CellStyle(
        backgroundColorHex: ExcelColor.fromHexString('#FFF3E0'),
        bold: true,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );

      // Headers
      final headers = [
        'الاسم',
        'الراتب',
        'الأيام',
        'فطور',
        'ق.فطور',
        'غداء',
        'ق.غداء',
        'إضافي',
        'ق.إضافي',
        'الإجمالي',
        'الاستقطاعات',
        'صافي المستحق',
      ];

      // Add title row
      sheet.merge(CellIndex.indexByString('A1'), CellIndex.indexByString('L1'));
      final titleCell = sheet.cell(CellIndex.indexByString('A1'));
      titleCell.value = TextCellValue('تقرير شامل للسائقين - ${DateFormat('yyyy-MM-dd').format(_startDate)} إلى ${DateFormat('yyyy-MM-dd').format(_endDate)}');
      titleCell.cellStyle = CellStyle(
        bold: true,
        fontSize: 14,
        horizontalAlign: HorizontalAlign.Center,
      );

      // Add headers (row 3)
      for (var i = 0; i < headers.length; i++) {
        final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 2));
        cell.value = TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
      }

      // Add data rows
      var rowIndex = 3;
      for (var i = 0; i < _selectedDrivers.length; i++) {
        final driver = _selectedDrivers[i];
        final data = _calculateDriverData(driver);
        final style = rowStyles[i % rowStyles.length];

        final rowData = [
          driver.name,
          data['salary'].toStringAsFixed(0),
          data['days'].toString(),
          data['breakfast'].toString(),
          data['breakfastCost'].toStringAsFixed(0),
          data['lunch'].toString(),
          data['lunchCost'].toStringAsFixed(0),
          data['overtimeHours'].toString(),
          data['overtimeCost'].toStringAsFixed(2),
          data['totalAdditions'].toStringAsFixed(2),
          data['totalDeductions'].toStringAsFixed(2),
          data['netPayable'].toStringAsFixed(2),
        ];

        for (var j = 0; j < rowData.length; j++) {
          final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: j, rowIndex: rowIndex));
          cell.value = TextCellValue(rowData[j]);
          cell.cellStyle = style;
        }
        rowIndex++;
      }

      // Add totals row
      final totals = _calculateTotals();
      final totalsData = [
        'الإجمالي',
        totals['salary'].toStringAsFixed(0),
        totals['days'].toString(),
        totals['breakfast'].toString(),
        totals['breakfastCost'].toStringAsFixed(0),
        totals['lunch'].toString(),
        totals['lunchCost'].toStringAsFixed(0),
        totals['overtimeHours'].toStringAsFixed(1),
        totals['overtimeCost'].toStringAsFixed(2),
        totals['totalAdditions'].toStringAsFixed(2),
        totals['totalDeductions'].toStringAsFixed(2),
        totals['netPayable'].toStringAsFixed(2),
      ];

      for (var j = 0; j < totalsData.length; j++) {
        final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: j, rowIndex: rowIndex));
        cell.value = TextCellValue(totalsData[j]);
        cell.cellStyle = totalsStyle;
      }

      // Set column widths
      sheet.setColumnWidth(0, 25); // الاسم
      for (var i = 1; i < 12; i++) {
        sheet.setColumnWidth(i, 15);
      }

      // Save file
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'تقرير_السائقين_${DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now())}.xlsx';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(excel.encode()!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم حفظ الملف: $fileName'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'فتح المجلد',
              textColor: Colors.white,
              onPressed: () async {
                // Open folder containing the file
                if (Platform.isWindows) {
                  await Process.run('explorer', [directory.path]);
                }
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في تصدير Excel: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _generatePDF() async {
    // Check if there are selected drivers
    if (_selectedDrivers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تحديد سائق واحد على الأقل')),
      );
      return;
    }

    final pdf = pw.Document();
    final font = await PdfGoogleFonts.amiriRegular();
    final fontBold = await PdfGoogleFonts.amiriBold();

    // Load Logo
    final logoImage = await imageFromAssetBundle('assets/logo.jpg');

    // Calculate totals
    final totals = _calculateTotals();

    // Prepare table data
    final List<List<String>> tableData = [
      // Header row - REVERSED (Net Payable first, Name last)
      [
        'صافي المستحق',
        'الاستقطاعات',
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

    // Data rows for selected drivers only
    for (var driver in _selectedDrivers) {
      final data = _calculateDriverData(driver);

      tableData.add([
        // REVERSED: Net Payable first, Name last
        data['netPayable'].toStringAsFixed(2),
        data['totalDeductions'].toStringAsFixed(2),
        data['totalAdditions'].toStringAsFixed(2),
        data['overtimeCost'].toStringAsFixed(2),
        data['overtimeHours'].toString(),
        data['lunchCost'].toStringAsFixed(0),
        data['lunch'].toString(),
        data['breakfastCost'].toStringAsFixed(0),
        data['breakfast'].toString(),
        data['days'].toString(),
        data['salary'].toStringAsFixed(0),
        driver.name,
      ]);
    }

    // Add totals row
    tableData.add([
      totals['netPayable'].toStringAsFixed(2),
      totals['totalDeductions'].toStringAsFixed(2),
      totals['totalAdditions'].toStringAsFixed(2),
      totals['overtimeCost'].toStringAsFixed(2),
      totals['overtimeHours'].toString(),
      totals['lunchCost'].toStringAsFixed(0),
      totals['lunch'].toString(),
      totals['breakfastCost'].toStringAsFixed(0),
      totals['breakfast'].toString(),
      totals['days'].toString(),
      totals['salary'].toStringAsFixed(0),
      'الإجمالي',
    ]);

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
                      pw.Text(
                        'عدد السائقين: ${_selectedDrivers.length}',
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
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 1),
              defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
              children: [
                // Header row
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.indigo),
                  children: tableData[0].map((cell) {
                    return pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        cell,
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 8,
                          color: PdfColors.white,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                // Data rows with alternating colors
                ...tableData.sublist(1, tableData.length - 1).asMap().entries.map((entry) {
                  final index = entry.key;
                  final row = entry.value;
                  return pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: _pdfRowColors[index % _pdfRowColors.length],
                    ),
                    children: row.map((cell) {
                      return pw.Padding(
                        padding: const pw.EdgeInsets.all(3),
                        child: pw.Text(
                          cell,
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 7,
                            color: PdfColors.black,
                          ),
                        ),
                      );
                    }).toList(),
                  );
                }),
                // Totals row
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.amber200),
                  children: tableData.last.map((cell) {
                    return pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        cell,
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 8,
                          color: PdfColors.black,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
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
          // Excel Export Button
          IconButton(
            icon: const Icon(Icons.table_chart, color: Colors.green),
            onPressed: (_selectedDrivers.isEmpty || _isLoading) ? null : _exportToExcel,
            tooltip: 'تصدير Excel',
          ),
          const SizedBox(width: 8),
          // PDF Print Button
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: (_selectedDrivers.isEmpty || _isLoading) ? null : _generatePDF,
            tooltip: 'طباعة PDF',
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    color: AppColors.primaryPink,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'جاري تحميل البيانات...',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Filter bar
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.grey.shade100,
                  child: Row(
                    children: [
                      Expanded(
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
                      const SizedBox(width: 12),
                      FilterChip(
                        label: Text(
                          _hideZeroTotal ? 'إظهار الكل' : 'إخفاء الأصفار',
                          style: TextStyle(
                            color: _hideZeroTotal ? Colors.white : Colors.black87,
                            fontSize: 12,
                          ),
                        ),
                        selected: _hideZeroTotal,
                        selectedColor: AppColors.primaryPink,
                        checkmarkColor: Colors.white,
                        onSelected: (value) {
                          setState(() {
                            _hideZeroTotal = value;
                            // Re-select all after filter change
                            _selectedDriverIds = _filteredDrivers.map((d) => d.id!).toSet();
                          });
                        },
                      ),
                    ],
                  ),
                ),

                // Selection info bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: AppColors.primaryPink.withValues(alpha: 0.05),
                  child: Row(
                    children: [
                      Checkbox(
                        value: _isAllSelected,
                        tristate: _selectedDriverIds.isNotEmpty && !_isAllSelected,
                        onChanged: (_) => _toggleSelectAll(),
                        activeColor: AppColors.primaryPink,
                      ),
                      GestureDetector(
                        onTap: _toggleSelectAll,
                        child: Text(
                          _isAllSelected ? 'إلغاء تحديد الكل' : 'تحديد الكل',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryPink.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'محدد: ${_selectedDriverIds.length} من ${_filteredDrivers.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryPink,
                          ),
                        ),
                      ),
                      const Spacer(),
                      // Quick export buttons
                      OutlinedButton.icon(
                        onPressed: (_selectedDrivers.isEmpty || _isLoading) ? null : _exportToExcel,
                        icon: const Icon(Icons.download, size: 18, color: Colors.green),
                        label: const Text('Excel', style: TextStyle(color: Colors.green)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.green),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ],
                  ),
                ),

                // Table
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Column(
                        children: [
                          // Data Table
                          DataTable(
                            headingRowColor: WidgetStateProperty.all(
                              AppColors.primaryPink.withValues(alpha: 0.15),
                            ),
                            dataRowMinHeight: 48,
                            dataRowMaxHeight: 56,
                            columns: const [
                              DataColumn(label: Text('')), // Checkbox column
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
                              DataColumn(label: Text('الاستقطاعات')),
                              DataColumn(label: Text('صافي المستحق')),
                            ],
                            rows: _filteredDrivers.asMap().entries.map((entry) {
                              final index = entry.key;
                              final driver = entry.value;
                              final data = _calculateDriverData(driver);
                              final isSelected = _selectedDriverIds.contains(driver.id);

                              return DataRow(
                                color: WidgetStateProperty.all(
                                  _rowColors[index % _rowColors.length],
                                ),
                                cells: [
                                  DataCell(
                                    Checkbox(
                                      value: isSelected,
                                      onChanged: (_) => _toggleDriverSelection(driver.id!),
                                      activeColor: AppColors.primaryPink,
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      driver.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF4F46E5),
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
                                  DataCell(Text(data['salary'].toStringAsFixed(0))),
                                  DataCell(Text(data['days'].toString())),
                                  DataCell(Text(data['breakfast'].toString())),
                                  DataCell(Text(data['breakfastCost'].toStringAsFixed(0))),
                                  DataCell(Text(data['lunch'].toString())),
                                  DataCell(Text(data['lunchCost'].toStringAsFixed(0))),
                                  DataCell(Text(data['overtimeHours'].toString())),
                                  DataCell(Text(data['overtimeCost'].toStringAsFixed(2))),
                                  DataCell(
                                    Text(
                                      data['totalAdditions'].toStringAsFixed(2),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      data['totalDeductions'].toStringAsFixed(2),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      data['netPayable'].toStringAsFixed(2),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),

                          // Totals Row
                          if (_selectedDrivers.isNotEmpty)
                            Builder(builder: (context) {
                              final totals = _calculateTotals();
                              return Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFE082),
                                  border: Border.all(color: Colors.orange.shade400, width: 2),
                                ),
                                child: DataTable(
                                  headingRowHeight: 0,
                                  dataRowMinHeight: 52,
                                  dataRowMaxHeight: 60,
                                  columns: List.generate(13, (_) => const DataColumn(label: SizedBox())),
                                  rows: [
                                    DataRow(
                                      color: WidgetStateProperty.all(const Color(0xFFFFE082)),
                                      cells: [
                                        const DataCell(
                                          Icon(Icons.functions, color: Colors.deepOrange, size: 28),
                                        ),
                                        const DataCell(
                                          Text(
                                            'الإجمالي',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: Colors.deepOrange,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['salary'].toStringAsFixed(0),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['days'].toString(),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['breakfast'].toString(),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['breakfastCost'].toStringAsFixed(0),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['lunch'].toString(),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['lunchCost'].toStringAsFixed(0),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['overtimeHours'].toStringAsFixed(1),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['overtimeCost'].toStringAsFixed(2),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['totalAdditions'].toStringAsFixed(2),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.green,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['totalDeductions'].toStringAsFixed(2),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.red,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            totals['netPayable'].toStringAsFixed(2),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.blue,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
