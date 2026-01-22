import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/theme/app_theme.dart';
import '../models/company_model.dart';
import '../services/firebase_service.dart';
import 'company_statement_screen.dart';

class AllCompaniesReportScreen extends StatefulWidget {
  const AllCompaniesReportScreen({super.key});

  @override
  State<AllCompaniesReportScreen> createState() =>
      _AllCompaniesReportScreenState();
}

class _AllCompaniesReportScreenState extends State<AllCompaniesReportScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  bool _isLoading = true;
  List<Company> _companies = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final companiesSnapshot = await _firebaseService.getCompaniesStream().first;
      _companies = companiesSnapshot;
    } catch (e) {
      debugPrint('Error loading companies data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _getBalanceColor(double balance) {
    if (balance < 0) return AppColors.error;
    if (balance > 0) return AppColors.success;
    return AppColors.textSecondary;
  }

  String _getBalanceStatus(double balance) {
    if (balance < 0) return 'مدين';
    if (balance > 0) return 'دائن';
    return 'متوازن';
  }

  Future<void> _generatePDF() async {
    if (_companies.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يوجد شركات لإنشاء التقرير')),
      );
      return;
    }

    final pdf = pw.Document();
    final font = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();

    // Load Logo
    final logoImage = await imageFromAssetBundle('assets/logo.jpg');

    // Calculate totals
    double totalDebit = 0;
    double totalCredit = 0;
    for (var company in _companies) {
      if (company.balance < 0) {
        totalDebit += company.balance.abs();
      } else {
        totalCredit += company.balance;
      }
    }

    // Prepare table data
    final List<List<String>> tableData = [
      ['الحالة', 'الرصيد', 'الهاتف', 'المسؤول', 'اسم الشركة'],
    ];

    for (var company in _companies) {
      tableData.add([
        _getBalanceStatus(company.balance),
        '${company.balance.abs().toStringAsFixed(2)} ر.س',
        company.phoneNumber,
        company.contactPerson,
        company.name,
      ]);
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        header: (context) => pw.Column(
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'تقرير شامل لجميع الشركات',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#1E293B'),
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'تاريخ التقرير: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
                pw.Container(
                  height: 50,
                  width: 50,
                  child: pw.Image(logoImage),
                ),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#F1F5F9'),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Column(
                    children: [
                      pw.Text(
                        'عدد الشركات',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.Text(
                        '${_companies.length}',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text(
                        'إجمالي المديونيات',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.Text(
                        '${totalDebit.toStringAsFixed(2)} ر.س',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#EF4444'),
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text(
                        'إجمالي الدائنيات',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.Text(
                        '${totalCredit.toStringAsFixed(2)} ر.س',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#10B981'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
          ],
        ),
        build: (pw.Context context) {
          return [
            pw.TableHelper.fromTextArray(
              context: context,
              data: tableData,
              border: pw.TableBorder.all(
                color: PdfColors.grey400,
                width: 0.5,
              ),
              headerStyle: pw.TextStyle(
                font: fontBold,
                fontSize: 11,
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#1E293B'),
              ),
              cellStyle: pw.TextStyle(
                font: font,
                fontSize: 10,
                color: PdfColors.black,
              ),
              cellAlignment: pw.Alignment.center,
              headerAlignment: pw.Alignment.center,
              cellPadding: const pw.EdgeInsets.all(6),
              headerPadding: const pw.EdgeInsets.all(8),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.2),
                1: const pw.FlexColumnWidth(1.5),
                2: const pw.FlexColumnWidth(1.5),
                3: const pw.FlexColumnWidth(1.5),
                4: const pw.FlexColumnWidth(2),
              },
            ),
          ];
        },
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerLeft,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'صفحة ${context.pageNumber} من ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
          ),
        ),
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) => pdf.save(),
      name: 'تقرير_الشركات_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    // Calculate totals
    double totalDebit = 0;
    double totalCredit = 0;
    for (var company in _companies) {
      if (company.balance < 0) {
        totalDebit += company.balance.abs();
      } else {
        totalCredit += company.balance;
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'تقرير شامل للشركات',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.sidebarDark,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(left: 8),
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.picture_as_pdf, size: 20),
              ),
              onPressed: (_companies.isEmpty || _isLoading) ? null : _generatePDF,
              tooltip: 'طباعة التقرير',
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryPink),
            )
          : Column(
              children: [
                // Summary Card
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.sidebarDark, const Color(0xFF334155)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.sidebarDark.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSummaryItem(
                        'عدد الشركات',
                        '${_companies.length}',
                        Icons.business_rounded,
                        Colors.white,
                      ),
                      Container(
                        width: 1,
                        height: 50,
                        color: Colors.white24,
                      ),
                      _buildSummaryItem(
                        'إجمالي المديونيات',
                        '${totalDebit.toStringAsFixed(2)} ر.س',
                        Icons.arrow_downward_rounded,
                        AppColors.error,
                      ),
                      Container(
                        width: 1,
                        height: 50,
                        color: Colors.white24,
                      ),
                      _buildSummaryItem(
                        'إجمالي الدائنيات',
                        '${totalCredit.toStringAsFixed(2)} ر.س',
                        Icons.arrow_upward_rounded,
                        AppColors.success,
                      ),
                    ],
                  ),
                ),

                // Companies List
                Expanded(
                  child: _companies.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(50),
                                ),
                                child: const Icon(
                                  Icons.business_outlined,
                                  size: 48,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                'لا توجد شركات',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: ListView.builder(
                              padding: EdgeInsets.zero,
                              itemCount: _companies.length + 1,
                              itemBuilder: (context, index) {
                                if (index == 0) {
                                  return _buildTableHeader();
                                }
                                final company = _companies[index - 1];
                                return _buildCompanyRow(
                                  company,
                                  index == _companies.length,
                                );
                              },
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }

  Widget _buildSummaryItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildTableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(color: AppColors.sidebarDark),
      child: const Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              'اسم الشركة',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'المسؤول',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'الرصيد',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              'الحالة',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompanyRow(Company company, bool isLast) {
    final balanceColor = _getBalanceColor(company.balance);
    final balanceStatus = _getBalanceStatus(company.balance);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CompanyStatementScreen(company: company),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : const Border(bottom: BorderSide(color: AppColors.background)),
        ),
        child: Row(
          children: [
            // Company Name
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryPink.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.business_rounded,
                      size: 18,
                      color: AppColors.primaryPink,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          company.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.sidebarDark,
                          ),
                        ),
                        Text(
                          company.phoneNumber,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Contact Person
            Expanded(
              flex: 2,
              child: Text(
                company.contactPerson,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ),

            // Balance
            Expanded(
              flex: 2,
              child: Text(
                '${company.balance.abs().toStringAsFixed(2)} ر.س',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: balanceColor,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            // Status
            Expanded(
              flex: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: balanceColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  balanceStatus,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: balanceColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
