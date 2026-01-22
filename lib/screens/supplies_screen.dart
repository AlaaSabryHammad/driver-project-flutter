import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/theme/app_theme.dart';
import '../models/supply_model.dart';
import '../models/product_model.dart';
import '../models/company_model.dart';
import '../models/vehicle_model.dart';
import '../services/firebase_service.dart';

class SuppliesScreen extends StatefulWidget {
  const SuppliesScreen({super.key});

  @override
  State<SuppliesScreen> createState() => _SuppliesScreenState();
}

class _SuppliesScreenState extends State<SuppliesScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  String? _selectedCompanyId;
  String? _selectedProductId;
  String? _selectedVehicleId;
  Vehicle? _selectedVehicle;
  DateTime _selectedDate = DateTime.now();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _sendToWebhook({
    required String supplyId,
    required String companyName,
    required String companyId,
    required String productName,
    required String productId,
    String? vehicleId,
    String? vehiclePlateNumber,
    required double quantity,
    required String unit,
    required double unitPrice,
    required double totalAmount,
    required DateTime supplyDate,
    String? notes,
    required DateTime createdAt,
  }) async {
    const webhookUrl =
        'https://n8n.srv1228658.hstgr.cloud/webhook/c51e5df0-64c6-4f33-8379-0f2d7b854f43';

    try {
      final payload = {
        'supply_id': supplyId,
        'company_name': companyName,
        'company_id': companyId,
        'product_name': productName,
        'product_id': productId,
        'vehicle_id': vehicleId,
        'vehicle_plate_number': vehiclePlateNumber,
        'quantity': quantity,
        'unit': unit,
        'unit_price': unitPrice,
        'total_amount': totalAmount,
        'supply_date': supplyDate.toIso8601String(),
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

      final response = await http.post(
        Uri.parse(webhookUrl),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ Webhook sent successfully: ${response.body}');
      } else {
        print('⚠️ Webhook failed with status: ${response.statusCode}');
      }
    } catch (e) {
      // Log error but don't fail the supply save operation
      print('❌ Error sending webhook: $e');
    }
  }

  Future<void> _addSupply() async {
    if (_selectedCompanyId == null ||
        _selectedProductId == null ||
        _selectedVehicleId == null ||
        _quantityController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى ملء جميع الحقول المطلوبة')),
      );
      return;
    }

    final quantity = double.tryParse(_quantityController.text) ?? 0;
    if (quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الكمية يجب أن تكون أكبر من صفر')),
      );
      return;
    }

    // Get selected product
    final products = await _firebaseService.getProductsStream().first;
    final selectedProduct = products.firstWhere(
      (p) => p.id == _selectedProductId,
    );

    final totalAmount = quantity * selectedProduct.price;

    final supply = Supply(
      id: '',
      companyId: _selectedCompanyId!,
      productId: _selectedProductId!,
      vehicleId: _selectedVehicleId,
      vehiclePlateNumber: _selectedVehicle?.plateNumber,
      quantity: quantity,
      unitPrice: selectedProduct.price,
      totalAmount: totalAmount,
      supplyDate: _selectedDate,
      notes: _notesController.text.isEmpty ? null : _notesController.text,
      createdAt: DateTime.now(),
    );

    try {
      // Save supply to Firestore
      final supplyId = await _firebaseService.addSupply(supply);

      // Fetch company and product details for webhook
      final companies = await _firebaseService.getCompaniesStream().first;
      final company = companies.firstWhere((c) => c.id == _selectedCompanyId);

      // Send to webhook asynchronously (don't await to avoid blocking UI)
      _sendToWebhook(
        supplyId: supplyId,
        companyName: company.name,
        companyId: company.id,
        productName: selectedProduct.name,
        productId: selectedProduct.id,
        vehicleId: _selectedVehicleId,
        vehiclePlateNumber: _selectedVehicle?.plateNumber,
        quantity: quantity,
        unit: selectedProduct.unit,
        unitPrice: selectedProduct.price,
        totalAmount: totalAmount,
        supplyDate: _selectedDate,
        notes: _notesController.text.isEmpty ? null : _notesController.text,
        createdAt: DateTime.now(),
      );

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم إضافة التوريد بنجاح')));
        // Clear form
        setState(() {
          _selectedCompanyId = null;
          _selectedProductId = null;
          _selectedVehicleId = null;
          _selectedVehicle = null;
          _selectedDate = DateTime.now();
          _quantityController.clear();
          _notesController.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'إدارة التوريدات',
                style: TextStyle(
                  fontSize: isMobile ? 24 : 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'إدارة توريدات الشركات والمنتجات',
                style: TextStyle(
                  fontSize: isMobile ? 13 : 14,
                  color: Colors.grey.shade600,
                ),
              ),
              SizedBox(height: isMobile ? 20 : 30),

              // Main content
              isMobile ? _buildMobileLayout() : _buildDesktopLayout(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildAddSupplyCard(true),
        const SizedBox(height: 20),
        _buildSuppliesListCard(true),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: _buildAddSupplyCard(false)),
        const SizedBox(width: 24),
        Expanded(flex: 3, child: _buildSuppliesListCard(false)),
      ],
    );
  }

  Widget _buildAddSupplyCard(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isMobile ? 8 : 10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPink.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.add_business_rounded,
                    color: AppColors.primaryPink,
                    size: isMobile ? 22 : 24,
                  ),
                ),
                SizedBox(width: isMobile ? 10 : 16),
                Flexible(
                  child: Text(
                    'إضافة توريد جديد',
                    style: TextStyle(
                      fontSize: isMobile ? 18 : 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 24),

            // Company dropdown
            StreamBuilder<List<Company>>(
              stream: _firebaseService.getCompaniesStream(),
              builder: (context, snapshot) {
                final companies = snapshot.data ?? [];
                return DropdownButtonFormField<String>(
                  value: _selectedCompanyId,
                  decoration: InputDecoration(
                    labelText: 'الشركة *',
                    prefixIcon: const Icon(Icons.business, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                  items: companies.map((company) {
                    return DropdownMenuItem(
                      value: company.id,
                      child: Text(
                        company.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCompanyId = value;
                    });
                  },
                  isExpanded: true,
                );
              },
            ),
            const SizedBox(height: 16),

            // Product dropdown
            StreamBuilder<List<Product>>(
              stream: _firebaseService.getProductsStream(),
              builder: (context, snapshot) {
                final products = snapshot.data ?? [];
                return DropdownButtonFormField<String>(
                  value: _selectedProductId,
                  decoration: InputDecoration(
                    labelText: 'المنتج *',
                    prefixIcon: const Icon(
                      Icons.inventory_2_outlined,
                      size: 20,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                  items: products.map((product) {
                    return DropdownMenuItem(
                      value: product.id,
                      child: Text(
                        '${product.name} (${product.price} ر.س/${product.unit})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedProductId = value;
                    });
                  },
                  isExpanded: true,
                );
              },
            ),
            const SizedBox(height: 16),

            // Vehicle dropdown
            StreamBuilder<List<Vehicle>>(
              stream: _firebaseService.getVehiclesStream(),
              builder: (context, snapshot) {
                final vehicles = snapshot.data ?? [];
                return DropdownButtonFormField<String>(
                  value: _selectedVehicleId,
                  decoration: InputDecoration(
                    labelText: 'السيارة *',
                    prefixIcon: const Icon(
                      Icons.directions_car_rounded,
                      size: 20,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                  items: vehicles.map((vehicle) {
                    return DropdownMenuItem(
                      value: vehicle.id,
                      child: Text(
                        '${vehicle.plateNumber} - ${vehicle.vehicleType} ${vehicle.model}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedVehicleId = value;
                      _selectedVehicle = vehicles.firstWhere(
                        (v) => v.id == value,
                      );
                    });
                  },
                  isExpanded: true,
                );
              },
            ),
            const SizedBox(height: 16),

            // Quantity
            StreamBuilder<List<Product>>(
              stream: _firebaseService.getProductsStream(),
              builder: (context, snapshot) {
                final products = snapshot.data ?? [];
                String unit = '';
                if (_selectedProductId != null) {
                  final product = products.cast<Product?>().firstWhere(
                    (p) => p?.id == _selectedProductId,
                    orElse: () => null,
                  );
                  unit = product?.unit ?? '';
                }

                return TextField(
                  controller: _quantityController,
                  decoration: InputDecoration(
                    labelText: 'الكمية *',
                    prefixIcon: const Icon(Icons.numbers, size: 20),
                    suffixText: unit,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                );
              },
            ),
            const SizedBox(height: 16),

            // Total Amount (calculated)
            StreamBuilder<List<Product>>(
              stream: _firebaseService.getProductsStream(),
              builder: (context, snapshot) {
                final products = snapshot.data ?? [];

                if (_selectedProductId != null &&
                    _quantityController.text.isNotEmpty) {
                  final product = products.cast<Product?>().firstWhere(
                    (p) => p?.id == _selectedProductId,
                    orElse: () => null,
                  );

                  if (product != null) {
                    final quantity =
                        double.tryParse(_quantityController.text) ?? 0;
                    final total = quantity * product.price;

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.success.withValues(alpha: 0.1),
                            AppColors.success.withValues(alpha: 0.05),
                          ],
                        ),
                        border: Border.all(color: AppColors.success, width: 2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calculate,
                            color: AppColors.success,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'المبلغ الإجمالي',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${total.toStringAsFixed(2)} ر.س',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: AppColors.success,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                }
                return const SizedBox.shrink();
              },
            ),
            const SizedBox(height: 16),

            // Date picker
            InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: AppColors.primaryPink,
                        ),
                      ),
                      child: child!,
                    );
                  },
                );
                if (date != null) {
                  setState(() {
                    _selectedDate = date;
                  });
                }
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey.shade50,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      color: AppColors.primaryPink,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تاريخ التوريد',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('yyyy-MM-dd').format(_selectedDate),
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Notes
            TextField(
              controller: _notesController,
              decoration: InputDecoration(
                labelText: 'ملاحظات (اختياري)',
                prefixIcon: const Icon(Icons.note_outlined, size: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),

            // Add button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _addSupply,
                icon: const Icon(Icons.add, size: 20),
                label: const Text(
                  'إضافة التوريد',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPink,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuppliesListCard(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isMobile ? 8 : 10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPurple.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.history,
                    color: AppColors.primaryPurple,
                    size: isMobile ? 22 : 24,
                  ),
                ),
                SizedBox(width: isMobile ? 10 : 16),
                Flexible(
                  child: Text(
                    'التوريدات الأخيرة',
                    style: TextStyle(
                      fontSize: isMobile ? 18 : 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          SizedBox(
            height: isMobile ? 400 : 600,
            child: StreamBuilder<List<Supply>>(
              stream: _firebaseService.getAllSuppliesStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final supplies = snapshot.data ?? [];
                if (supplies.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 64,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'لا توجد توريدات',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return StreamBuilder<List<Company>>(
                  stream: _firebaseService.getCompaniesStream(),
                  builder: (context, compSnapshot) {
                    final companies = compSnapshot.data ?? [];

                    return StreamBuilder<List<Product>>(
                      stream: _firebaseService.getProductsStream(),
                      builder: (context, prodSnapshot) {
                        final products = prodSnapshot.data ?? [];

                        return ListView.builder(
                          itemCount: supplies.length,
                          padding: EdgeInsets.all(isMobile ? 12 : 16),
                          itemBuilder: (context, index) {
                            final supply = supplies[index];
                            final company = companies
                                .cast<Company?>()
                                .firstWhere(
                                  (c) => c?.id == supply.companyId,
                                  orElse: () => Company(
                                    id: '',
                                    name: '---',
                                    contactPerson: '',
                                    phoneNumber: '',
                                    balance: 0,
                                    createdAt: DateTime.now(),
                                    updatedAt: DateTime.now(),
                                  ),
                                );
                            final product = products
                                .cast<Product?>()
                                .firstWhere(
                                  (p) => p?.id == supply.productId,
                                  orElse: () => Product(
                                    id: '',
                                    name: '---',
                                    unit: '',
                                    price: 0,
                                    createdAt: DateTime.now(),
                                    updatedAt: DateTime.now(),
                                  ),
                                );

                            return Container(
                              margin: EdgeInsets.only(
                                bottom: isMobile ? 8 : 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isMobile ? 10 : 16,
                                  vertical: isMobile ? 10 : 12,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Leading Icon
                                    Container(
                                      padding: EdgeInsets.all(
                                        isMobile ? 8 : 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryPink.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.business_center,
                                        color: AppColors.primaryPink,
                                        size: isMobile ? 20 : 24,
                                      ),
                                    ),
                                    SizedBox(width: isMobile ? 10 : 12),

                                    // Middle Section (Title & Subtitle)
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            company!.name,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: isMobile ? 13 : 15,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          SizedBox(height: isMobile ? 4 : 8),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.inventory_2,
                                                size: isMobile ? 12 : 14,
                                                color: Colors.grey.shade600,
                                              ),
                                              SizedBox(width: isMobile ? 4 : 6),
                                              Expanded(
                                                child: Text(
                                                  '${product!.name}: ${supply.quantity} ${product.unit}',
                                                  style: TextStyle(
                                                    fontSize: isMobile
                                                        ? 11
                                                        : 13,
                                                    color: Colors.grey.shade700,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (supply.vehiclePlateNumber !=
                                              null) ...[
                                            SizedBox(height: isMobile ? 2 : 4),
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.directions_car,
                                                  size: isMobile ? 12 : 14,
                                                  color: AppColors.primaryPink,
                                                ),
                                                SizedBox(
                                                  width: isMobile ? 4 : 6,
                                                ),
                                                Flexible(
                                                  child: Text(
                                                    supply.vehiclePlateNumber!,
                                                    style: TextStyle(
                                                      fontSize: isMobile
                                                          ? 11
                                                          : 13,
                                                      color:
                                                          AppColors.primaryPink,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                          SizedBox(height: isMobile ? 2 : 4),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.calendar_today,
                                                size: isMobile ? 12 : 14,
                                                color: Colors.grey.shade600,
                                              ),
                                              SizedBox(width: isMobile ? 4 : 6),
                                              Flexible(
                                                child: Text(
                                                  DateFormat(
                                                    isMobile
                                                        ? 'dd/MM'
                                                        : 'yyyy-MM-dd',
                                                  ).format(supply.supplyDate),
                                                  style: TextStyle(
                                                    fontSize: isMobile
                                                        ? 11
                                                        : 13,
                                                    color: Colors.grey.shade700,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),

                                    SizedBox(width: isMobile ? 8 : 12),

                                    // Trailing Section (Price & Delete)
                                    Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${supply.totalAmount.toStringAsFixed(0)} ر.س',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: isMobile ? 13 : 16,
                                            color: AppColors.success,
                                          ),
                                        ),
                                        SizedBox(height: isMobile ? 4 : 4),
                                        InkWell(
                                          onTap: () {
                                            showDialog(
                                              context: context,
                                              builder: (context) => AlertDialog(
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                                title: const Text(
                                                  'تأكيد الحذف',
                                                ),
                                                content: const Text(
                                                  'هل أنت متأكد من حذف هذا التوريد؟\nسيتم خصم المبلغ من رصيد الشركة.',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(context),
                                                    child: const Text('إلغاء'),
                                                  ),
                                                  ElevatedButton(
                                                    onPressed: () async {
                                                      try {
                                                        Navigator.pop(context);
                                                        await _firebaseService
                                                            .deleteSupply(
                                                              supply.id,
                                                              supply.companyId,
                                                              supply
                                                                  .totalAmount,
                                                            );
                                                        if (context.mounted) {
                                                          ScaffoldMessenger.of(
                                                            context,
                                                          ).showSnackBar(
                                                            const SnackBar(
                                                              content: Text(
                                                                'تم حذف التوريد بنجاح',
                                                              ),
                                                              backgroundColor:
                                                                  AppColors
                                                                      .success,
                                                            ),
                                                          );
                                                        }
                                                      } catch (e) {
                                                        if (context.mounted) {
                                                          ScaffoldMessenger.of(
                                                            context,
                                                          ).showSnackBar(
                                                            SnackBar(
                                                              content: Text(
                                                                'خطأ في الحذف: $e',
                                                              ),
                                                              backgroundColor:
                                                                  AppColors
                                                                      .error,
                                                            ),
                                                          );
                                                        }
                                                      }
                                                    },
                                                    style:
                                                        ElevatedButton.styleFrom(
                                                          backgroundColor:
                                                              Colors.red,
                                                          foregroundColor:
                                                              Colors.white,
                                                        ),
                                                    child: const Text('حذف'),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.all(8),
                                            child: Icon(
                                              Icons.delete_outline,
                                              color: Colors.red,
                                              size: isMobile ? 20 : 22,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
