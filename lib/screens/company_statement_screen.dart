import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/theme/app_theme.dart';
import '../models/company_model.dart';
import '../models/supply_model.dart';
import '../models/receipt_model.dart';
import '../models/product_model.dart';
import '../services/firebase_service.dart';

class CompanyStatementScreen extends StatefulWidget {
  final Company company;

  const CompanyStatementScreen({super.key, required this.company});

  @override
  State<CompanyStatementScreen> createState() => _CompanyStatementScreenState();
}

class _CompanyStatementScreenState extends State<CompanyStatementScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  DateTime? _startDate;
  DateTime? _endDate;
  String _filterType = 'الكل';

  bool get isMobile => MediaQuery.of(context).size.width < 600;

  Color _getBalanceColor(double balance) {
    if (balance < 0) return AppColors.error;
    if (balance > 0) return AppColors.success;
    return AppColors.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'كشف حساب - ${widget.company.name}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.sidebarDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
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
              onPressed: _printStatement,
              tooltip: 'طباعة كشف الحساب',
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Company Info Card
          _buildCompanyInfoCard(),

          // Filters
          _buildFiltersSection(),

          // Transactions List
          Expanded(child: _buildTransactionsList()),
        ],
      ),
    );
  }

  Widget _buildCompanyInfoCard() {
    final balanceColor = _getBalanceColor(widget.company.balance);
    final balanceStatus = widget.company.balance < 0
        ? 'مدين'
        : widget.company.balance > 0
        ? 'دائن'
        : 'متوازن';

    return Container(
      margin: EdgeInsets.all(isMobile ? 12 : 16),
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
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Company Info
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.business,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.company.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.person_outline,
                    'المسؤول',
                    widget.company.contactPerson,
                  ),
                  const SizedBox(height: 6),
                  _buildInfoRow(
                    Icons.phone_outlined,
                    'الهاتف',
                    widget.company.phoneNumber,
                  ),
                  const SizedBox(height: 16),
                  // Balance Section
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'الرصيد الحالي',
                              style: TextStyle(fontSize: 12, color: Colors.white70),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: balanceColor.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                balanceStatus,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: balanceColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${widget.company.balance.abs().toStringAsFixed(2)} ر.س',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: balanceColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  // Company Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.business,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.company.name,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildInfoRow(
                          Icons.person_outline,
                          'المسؤول',
                          widget.company.contactPerson,
                        ),
                        const SizedBox(height: 8),
                        _buildInfoRow(
                          Icons.phone_outlined,
                          'الهاتف',
                          widget.company.phoneNumber,
                        ),
                      ],
                    ),
                  ),

                  // Balance Section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'الرصيد الحالي',
                          style: TextStyle(fontSize: 13, color: Colors.white70),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${widget.company.balance.abs().toStringAsFixed(2)} ر.س',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: balanceColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: balanceColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            balanceStatus,
                            style: TextStyle(
                              fontSize: 13,
                              color: balanceColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.white54),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 13, color: Colors.white54),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildFiltersSection() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 16),
      padding: EdgeInsets.all(isMobile ? 12 : 20),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryPink.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.filter_list_rounded,
                  color: AppColors.primaryPink,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'فلترة الحركات',
                  style: TextStyle(
                    fontSize: isMobile ? 14 : 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.sidebarDark,
                  ),
                ),
              ),
              if (_startDate != null || _filterType != 'الكل')
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _startDate = null;
                      _endDate = null;
                      _filterType = 'الكل';
                    });
                  },
                  icon: const Icon(Icons.clear, size: 18),
                  label: Text(isMobile ? '' : 'مسح'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    padding: isMobile ? EdgeInsets.zero : null,
                    minimumSize: isMobile ? const Size(40, 40) : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          isMobile
              ? Column(
                  children: [
                    // Filter Type
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonFormField<String>(
                        value: _filterType,
                        decoration: const InputDecoration(
                          labelText: 'نوع الحركة',
                          labelStyle: TextStyle(color: AppColors.textSecondary),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        borderRadius: BorderRadius.circular(12),
                        isExpanded: true,
                        items: [
                          _buildFilterDropdownItem(
                            'الكل',
                            Icons.all_inclusive,
                            AppColors.textSecondary,
                          ),
                          _buildFilterDropdownItem(
                            'توريدات',
                            Icons.local_shipping_outlined,
                            AppColors.error,
                          ),
                          _buildFilterDropdownItem(
                            'سندات',
                            Icons.receipt_long_outlined,
                            AppColors.success,
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _filterType = value ?? 'الكل';
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Date Range
                    InkWell(
                      onTap: _selectDateRange,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _startDate != null
                                ? AppColors.primaryPink
                                : const Color(0xFFE2E8F0),
                          ),
                          color: _startDate != null
                              ? AppColors.primaryPink.withValues(alpha: 0.05)
                              : null,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 20,
                              color: _startDate != null
                                  ? AppColors.primaryPink
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _startDate == null
                                    ? 'اختر الفترة'
                                    : '${DateFormat('dd/MM').format(_startDate!)} - ${DateFormat('dd/MM').format(_endDate!)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: _startDate != null
                                      ? AppColors.primaryPink
                                      : AppColors.textSecondary,
                                  fontWeight: _startDate != null
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _startDate != null
                                  ? AppColors.primaryPink
                                  : AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    // Filter Type
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: DropdownButtonFormField<String>(
                          value: _filterType,
                          decoration: const InputDecoration(
                            labelText: 'نوع الحركة',
                            labelStyle: TextStyle(color: AppColors.textSecondary),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          borderRadius: BorderRadius.circular(12),
                          items: [
                            _buildFilterDropdownItem(
                              'الكل',
                              Icons.all_inclusive,
                              AppColors.textSecondary,
                            ),
                            _buildFilterDropdownItem(
                              'توريدات',
                              Icons.local_shipping_outlined,
                              AppColors.error,
                            ),
                            _buildFilterDropdownItem(
                              'سندات',
                              Icons.receipt_long_outlined,
                              AppColors.success,
                            ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _filterType = value ?? 'الكل';
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Date Range
                    Expanded(
                      child: InkWell(
                        onTap: _selectDateRange,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _startDate != null
                                  ? AppColors.primaryPink
                                  : const Color(0xFFE2E8F0),
                            ),
                            color: _startDate != null
                                ? AppColors.primaryPink.withValues(alpha: 0.05)
                                : null,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 20,
                                color: _startDate != null
                                    ? AppColors.primaryPink
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _startDate == null
                                      ? 'اختر الفترة'
                                      : '${DateFormat('dd/MM').format(_startDate!)} - ${DateFormat('dd/MM').format(_endDate!)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _startDate != null
                                        ? AppColors.primaryPink
                                        : AppColors.textSecondary,
                                    fontWeight: _startDate != null
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: _startDate != null
                                    ? AppColors.primaryPink
                                    : AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  DropdownMenuItem<String> _buildFilterDropdownItem(
    String value,
    IconData icon,
    Color color,
  ) {
    return DropdownMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Text(value, style: TextStyle(color: AppColors.sidebarDark)),
        ],
      ),
    );
  }

  Widget _buildTransactionsList() {
    return StreamBuilder<List<Supply>>(
      stream: _firebaseService.getCompanySuppliesStream(widget.company.id),
      builder: (context, suppliesSnapshot) {
        return StreamBuilder<List<Receipt>>(
          stream: _firebaseService.getCompanyReceiptsStream(widget.company.id),
          builder: (context, receiptsSnapshot) {
            if (suppliesSnapshot.connectionState == ConnectionState.waiting ||
                receiptsSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primaryPink),
              );
            }

            final supplies = suppliesSnapshot.data ?? [];
            final receipts = receiptsSnapshot.data ?? [];

            final transactions = _combineTransactions(supplies, receipts);

            if (transactions.isEmpty) {
              return Center(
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
                        Icons.receipt_long_outlined,
                        size: 48,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'لا توجد حركات لهذه الشركة',
                      style: TextStyle(
                        fontSize: 18,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'ستظهر هنا جميع التوريدات وسندات القبض',
                      style: TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              );
            }

            double runningBalance = 0;

            return StreamBuilder<List<Product>>(
              stream: _firebaseService.getProductsStream(),
              builder: (context, productsSnapshot) {
                return Container(
                  margin: const EdgeInsets.all(16),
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
                      itemCount: transactions.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _buildTableHeader();
                        }

                        final transaction = transactions[index - 1];
                        final isSupply = transaction['type'] == 'supply';
                        final amount = transaction['amount'] as double;

                        if (isSupply) {
                          runningBalance -= amount;
                        } else {
                          runningBalance += amount;
                        }

                        return _buildTransactionRow(
                          transaction: transaction,
                          isSupply: isSupply,
                          amount: amount,
                          runningBalance: runningBalance,
                          isLast: index == transactions.length,
                        );
                      },
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildTableHeader() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 20, vertical: isMobile ? 12 : 16),
      decoration: const BoxDecoration(color: AppColors.sidebarDark),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              'التاريخ',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: isMobile ? 10 : 14,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'البيان',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: isMobile ? 10 : 14,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'مدين',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: isMobile ? 10 : 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'دائن',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: isMobile ? 10 : 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'الرصيد',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: isMobile ? 10 : 14,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionRow({
    required Map<String, dynamic> transaction,
    required bool isSupply,
    required double amount,
    required double runningBalance,
    required bool isLast,
  }) {
    final balanceColor = _getBalanceColor(runningBalance);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 20, vertical: isMobile ? 10 : 16),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.background)),
      ),
      child: Row(
        children: [
          // Date
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isMobile ? 4 : 6),
                  decoration: BoxDecoration(
                    color: isSupply
                        ? AppColors.error.withValues(alpha: 0.1)
                        : AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    isSupply
                        ? Icons.local_shipping_outlined
                        : Icons.receipt_long_outlined,
                    size: isMobile ? 10 : 14,
                    color: isSupply
                        ? AppColors.error
                        : AppColors.success,
                  ),
                ),
                SizedBox(width: isMobile ? 4 : 8),
                Flexible(
                  child: Text(
                    DateFormat(
                      isMobile ? 'dd/MM' : 'dd/MM/yyyy',
                    ).format(transaction['date'] as DateTime),
                    style: TextStyle(
                      fontSize: isMobile ? 9 : 13,
                      color: AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Description
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction['description'] as String,
                  style: TextStyle(
                    fontSize: isMobile ? 10 : 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.sidebarDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                if (transaction['notes'] != null && !isMobile)
                  Text(
                    transaction['notes'] as String,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),

          // Debit
          Expanded(
            flex: 2,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 2 : 8, vertical: isMobile ? 2 : 4),
              decoration: BoxDecoration(
                color: isSupply
                    ? AppColors.error.withValues(alpha: 0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  isSupply ? amount.toStringAsFixed(isMobile ? 0 : 2) : '-',
                  style: TextStyle(
                    fontSize: isMobile ? 10 : 14,
                    color: isSupply
                        ? AppColors.error
                        : const Color(0xFF94A3B8),
                    fontWeight: isSupply ? FontWeight.w600 : FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),

          // Credit
          Expanded(
            flex: 2,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 2 : 8, vertical: isMobile ? 2 : 4),
              decoration: BoxDecoration(
                color: !isSupply
                    ? AppColors.success.withValues(alpha: 0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  !isSupply ? amount.toStringAsFixed(isMobile ? 0 : 2) : '-',
                  style: TextStyle(
                    fontSize: isMobile ? 10 : 14,
                    color: !isSupply
                        ? AppColors.success
                        : const Color(0xFF94A3B8),
                    fontWeight: !isSupply ? FontWeight.w600 : FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),

          // Running Balance
          Expanded(
            flex: 2,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 4 : 10, vertical: isMobile ? 4 : 6),
              decoration: BoxDecoration(
                color: balanceColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${runningBalance.abs().toStringAsFixed(isMobile ? 0 : 2)}${runningBalance < 0 ? '-' : ''}',
                  style: TextStyle(
                    fontSize: isMobile ? 10 : 14,
                    fontWeight: FontWeight.bold,
                    color: balanceColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _combineTransactions(
    List<Supply> supplies,
    List<Receipt> receipts,
  ) {
    List<Map<String, dynamic>> transactions = [];

    if (_filterType == 'الكل' || _filterType == 'توريدات') {
      for (var supply in supplies) {
        if (_isDateInRange(supply.supplyDate)) {
          transactions.add({
            'type': 'supply',
            'date': supply.supplyDate,
            'description': 'توريد',
            'amount': supply.totalAmount,
            'notes': supply.notes,
            'object': supply,
          });
        }
      }
    }

    if (_filterType == 'الكل' || _filterType == 'سندات') {
      for (var receipt in receipts) {
        if (_isDateInRange(receipt.receiptDate)) {
          transactions.add({
            'type': 'receipt',
            'date': receipt.receiptDate,
            'description': 'سند قبض - ${receipt.paymentMethod}',
            'amount': receipt.amount,
            'notes': receipt.notes,
            'object': receipt,
          });
        }
      }
    }

    transactions.sort(
      (a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime),
    );

    return transactions;
  }

  bool _isDateInRange(DateTime date) {
    if (_startDate == null || _endDate == null) return true;
    return date.isAfter(_startDate!.subtract(const Duration(days: 1))) &&
        date.isBefore(_endDate!.add(const Duration(days: 1)));
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      locale: const Locale('ar'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryPink,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.sidebarDark,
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

  Future<void> _printStatement() async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) =>
            const Center(child: CircularProgressIndicator(color: Colors.white)),
      );

      // Get transactions data
      final supplies = await _firebaseService
          .getCompanySuppliesStream(widget.company.id)
          .first;
      final receipts = await _firebaseService
          .getCompanyReceiptsStream(widget.company.id)
          .first;
      final transactions = _combineTransactions(supplies, receipts);

      // Load Arabic font
      final arabicFont = await PdfGoogleFonts.cairoRegular();
      final arabicFontBold = await PdfGoogleFonts.cairoBold();

      // Create PDF
      final pdf = pw.Document();

      // Calculate running balance for display
      double runningBalance = 0;
      List<Map<String, dynamic>> transactionsWithBalance = [];

      for (var transaction in transactions) {
        final isSupply = transaction['type'] == 'supply';
        final amount = transaction['amount'] as double;

        if (isSupply) {
          runningBalance -= amount;
        } else {
          runningBalance += amount;
        }

        transactionsWithBalance.add({
          ...transaction,
          'runningBalance': runningBalance,
        });
      }

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          textDirection: pw.TextDirection.rtl,
          theme: pw.ThemeData.withFont(base: arabicFont, bold: arabicFontBold),
          build: (context) => [
            // Header
            pw.Container(
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#1E293B'),
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'كشف حساب الشركة',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            widget.company.name,
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 18,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            'المسؤول: ${widget.company.contactPerson}',
                            style: pw.TextStyle(
                              color: PdfColors.grey300,
                              fontSize: 12,
                            ),
                          ),
                          pw.Text(
                            'الهاتف: ${widget.company.phoneNumber}',
                            style: pw.TextStyle(
                              color: PdfColors.grey300,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            'الرصيد الحالي',
                            style: pw.TextStyle(
                              color: PdfColors.grey400,
                              fontSize: 10,
                            ),
                          ),
                          pw.Text(
                            '${widget.company.balance.abs().toStringAsFixed(2)} ر.س',
                            style: pw.TextStyle(
                              color: widget.company.balance < 0
                                  ? PdfColor.fromHex('#EF4444')
                                  : widget.company.balance > 0
                                  ? PdfColor.fromHex('#10B981')
                                  : PdfColors.grey,
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            widget.company.balance < 0
                                ? 'مدين'
                                : widget.company.balance > 0
                                ? 'دائن'
                                : 'متوازن',
                            style: pw.TextStyle(
                              color: widget.company.balance < 0
                                  ? PdfColor.fromHex('#EF4444')
                                  : widget.company.balance > 0
                                  ? PdfColor.fromHex('#10B981')
                                  : PdfColors.grey,
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'تاريخ الطباعة: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
                    style: pw.TextStyle(color: PdfColors.grey400, fontSize: 10),
                  ),
                  if (_startDate != null)
                    pw.Text(
                      'الفترة: ${DateFormat('yyyy-MM-dd').format(_startDate!)} - ${DateFormat('yyyy-MM-dd').format(_endDate!)}',
                      style: pw.TextStyle(
                        color: PdfColors.grey400,
                        fontSize: 10,
                      ),
                    ),
                ],
              ),
            ),

            pw.SizedBox(height: 20),

            // Transactions Table
            if (transactionsWithBalance.isEmpty)
              pw.Center(
                child: pw.Text(
                  'لا توجد حركات',
                  style: const pw.TextStyle(fontSize: 14),
                ),
              )
            else
              pw.Table(
                border: pw.TableBorder.all(color: PdfColor.fromHex('#E5E7EB')),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(3),
                  2: const pw.FlexColumnWidth(2),
                  3: const pw.FlexColumnWidth(2),
                  4: const pw.FlexColumnWidth(2),
                },
                children: [
                  // Header
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#1E293B'),
                    ),
                    children: [
                      _buildPdfTableHeader('التاريخ'),
                      _buildPdfTableHeader('البيان'),
                      _buildPdfTableHeader('مدين'),
                      _buildPdfTableHeader('دائن'),
                      _buildPdfTableHeader('الرصيد'),
                    ],
                  ),
                  // Data rows
                  ...transactionsWithBalance.map((transaction) {
                    final isSupply = transaction['type'] == 'supply';
                    final amount = transaction['amount'] as double;
                    final balance = transaction['runningBalance'] as double;

                    return pw.TableRow(
                      decoration: pw.BoxDecoration(
                        color:
                            transactionsWithBalance.indexOf(transaction) % 2 ==
                                0
                            ? PdfColors.white
                            : PdfColor.fromHex('#F9FAFB'),
                      ),
                      children: [
                        _buildPdfTableCell(
                          DateFormat(
                            'dd/MM/yyyy',
                          ).format(transaction['date'] as DateTime),
                        ),
                        _buildPdfTableCell(
                          transaction['description'] as String,
                          align: pw.TextAlign.right,
                        ),
                        _buildPdfTableCell(
                          isSupply ? amount.toStringAsFixed(2) : '-',
                          color: isSupply
                              ? PdfColor.fromHex('#EF4444')
                              : PdfColors.grey,
                          bold: isSupply,
                        ),
                        _buildPdfTableCell(
                          !isSupply ? amount.toStringAsFixed(2) : '-',
                          color: !isSupply
                              ? PdfColor.fromHex('#10B981')
                              : PdfColors.grey,
                          bold: !isSupply,
                        ),
                        _buildPdfTableCell(
                          '${balance.abs().toStringAsFixed(2)}${balance < 0 ? '-' : ''}',
                          color: balance < 0
                              ? PdfColor.fromHex('#EF4444')
                              : balance > 0
                              ? PdfColor.fromHex('#10B981')
                              : PdfColors.grey,
                          bold: true,
                        ),
                      ],
                    );
                  }),
                ],
              ),
          ],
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

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Show print dialog
      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name:
            'كشف_حساب_${widget.company.name}_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf',
      );
    } catch (e) {
      // Close loading dialog if open
      if (mounted) Navigator.pop(context);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('خطأ في إنشاء الطباعة: $e')),
              ],
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  pw.Widget _buildPdfTableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
          fontSize: 12,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildPdfTableCell(
    String text, {
    PdfColor? color,
    bool bold = false,
    pw.TextAlign align = pw.TextAlign.center,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: color ?? PdfColors.black,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontSize: 11,
        ),
        textAlign: align,
      ),
    );
  }
}
