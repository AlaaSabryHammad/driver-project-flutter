import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/driver_model.dart';
import '../models/user_model.dart';
import '../models/vehicle_model.dart';
import '../models/deduction_model.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import '../core/theme/app_theme.dart';
import 'driver_details_screen.dart';
import 'driver_reports_screen.dart';

class DriversScreen extends StatefulWidget {
  final String? initialStatusFilter;

  const DriversScreen({super.key, this.initialStatusFilter});

  @override
  State<DriversScreen> createState() => _DriversScreenState();
}

class _DriversScreenState extends State<DriversScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();

  // Form controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _vehicleNumberController = TextEditingController();
  final _basicSalaryController = TextEditingController();
  String _selectedStatus = 'active';
  String? _selectedVehicleId;
  String? _selectedVehiclePlate;

  bool _isSearching = false;
  UserModel? _currentUser;
  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatusFilter;
    _loadUserData();
  }

  @override
  void didUpdateWidget(covariant DriversScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatusFilter != widget.initialStatusFilter) {
      setState(() {
        _statusFilter = widget.initialStatusFilter;
      });
    }
  }

  Future<void> _loadUserData() async {
    try {
      final user = _authService.currentUser;
      if (user != null) {
        final userData = await _authService.getUserData(user.uid);
        setState(() {
          _currentUser = userData;
        });
      }
    } catch (e) {
      // Handle error
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _vehicleNumberController.dispose();
    _basicSalaryController.dispose();
    super.dispose();
  }

  void _clearForm() {
    _nameController.clear();
    _emailController.clear();
    _passwordController.clear();
    _phoneController.clear();
    _vehicleNumberController.clear();
    _basicSalaryController.clear();
    setState(() {
      _selectedStatus = 'active';
      _selectedVehicleId = null;
      _selectedVehiclePlate = null;
    });
  }

  Future<void> _addDriver() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('جاري إضافة السائق...'),
            backgroundColor: Colors.blue,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      // 1. Create User Account
      final userId = await _authService.createDriverUser(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
      );

      // 2. Create Driver Document
      final driver = Driver(
        userId: userId,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        vehicleNumber:
            _selectedVehiclePlate ?? _vehicleNumberController.text.trim(),
        status: _selectedStatus,
        basicSalary: double.tryParse(_basicSalaryController.text.trim()) ?? 0.0,
        createdAt: DateTime.now(),
      );

      // Add driver and get the document reference
      await _firebaseService.addDriver(driver);

      // 3. If a vehicle was selected, assign the driver to that vehicle
      if (_selectedVehicleId != null) {
        // Get the newly created driver's ID
        final driversSnapshot = await _firebaseService.getDriversStream().first;
        final newDriver = driversSnapshot.firstWhere(
          (d) => d.userId == userId,
          orElse: () => driver,
        );

        if (newDriver.id != null) {
          await _firebaseService.assignDriverToVehicle(
            _selectedVehicleId!,
            newDriver.id!,
            _nameController.text.trim(),
          );
        }
      }

      _clearForm();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إضافة السائق وإنشاء حسابه بنجاح'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل في إضافة السائق: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _showEditDialog(Driver driver) async {
    final editNameController = TextEditingController(text: driver.name);
    final editPhoneController = TextEditingController(text: driver.phone);
    // Initialize with existing email if available
    final editEmailController = TextEditingController(text: driver.email ?? '');
    final editBasicSalaryController = TextEditingController(
      text: driver.basicSalary.toString(),
    );
    String editStatus = driver.status;
    String? editSelectedVehicleId;
    String editVehiclePlate = driver.vehicleNumber;

    // Get the current vehicle assigned to this driver
    final currentVehicle = await _firebaseService.getVehicleForDriver(driver.id!).first;
    if (currentVehicle != null) {
      editSelectedVehicleId = currentVehicle.id;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.edit_outlined,
                  color: Color(0xFF10B981),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'تعديل بيانات السائق',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 400, // Fixed width for desktop/tablet consistency
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: editNameController,
                    decoration: InputDecoration(
                      labelText: 'اسم السائق',
                      prefixIcon: const Icon(Icons.person_outline, size: 20),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: editEmailController,
                    decoration: InputDecoration(
                      labelText: 'البريد الإلكتروني',
                      prefixIcon: const Icon(Icons.email_outlined, size: 20),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: editPhoneController,
                          decoration: InputDecoration(
                            labelText: 'رقم الهاتف',
                            prefixIcon: const Icon(
                              Icons.phone_outlined,
                              size: 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                            ),
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Vehicle Selection Dropdown
                      Expanded(
                        child: StreamBuilder<List<Vehicle>>(
                          stream: _firebaseService.getVehiclesStream(),
                          builder: (context, snapshot) {
                            final allVehicles = snapshot.data ?? [];
                            // Filter: show unassigned vehicles + currently assigned vehicle
                            final availableVehicles = allVehicles.where((v) {
                              return v.driverId == null ||
                                     v.driverId!.isEmpty ||
                                     v.driverId == driver.id ||
                                     v.id == editSelectedVehicleId;
                            }).toList();

                            return DropdownButtonFormField<String?>(
                              value: editSelectedVehicleId,
                              decoration: InputDecoration(
                                labelText: 'رقم المركبة',
                                prefixIcon: const Icon(
                                  Icons.local_shipping_outlined,
                                  size: 20,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                              ),
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('بدون سيارة'),
                                ),
                                ...availableVehicles.map(
                                  (vehicle) => DropdownMenuItem<String?>(
                                    value: vehicle.id,
                                    child: Text(
                                      vehicle.plateNumber,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  editSelectedVehicleId = value;
                                  if (value != null) {
                                    final selectedVehicle = availableVehicles.firstWhere(
                                      (v) => v.id == value,
                                    );
                                    editVehiclePlate = selectedVehicle.plateNumber;
                                  } else {
                                    editVehiclePlate = '';
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: editBasicSalaryController,
                    decoration: InputDecoration(
                      labelText: 'الراتب الأساسي',
                      prefixIcon: const Icon(
                        Icons.monetization_on_outlined,
                        size: 20,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: editStatus,
                    decoration: InputDecoration(
                      labelText: 'الحالة',
                      prefixIcon: const Icon(
                        Icons.toggle_on_outlined,
                        size: 20,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'active', child: Text('نشط')),
                      DropdownMenuItem(
                        value: 'inactive',
                        child: Text('غير نشط'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => editStatus = value!);
                    },
                  ),
                  const SizedBox(height: 24),

                  // Change Password Button (Simulated via Reset Email)
                  if (driver.email != null && driver.email!.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          // Confirm dialog first
                          final confirmReset = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('تغيير كلمة المرور'),
                              content: Text(
                                'سيتم إرسال رابط إعادة تعيين كلمة المرور إلى البريد الإلكتروني: ${driver.email}',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('إلغاء'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('إرسال'),
                                ),
                              ],
                            ),
                          );

                          if (confirmReset == true) {
                            final messenger = ScaffoldMessenger.of(context);
                            if (mounted) Navigator.pop(context);

                            try {
                              await _authService.resetPassword(driver.email!);
                              if (mounted) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'تم إرسال رابط إعادة التعيين بنجاح',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text('فشل في الإرسال: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          }
                        },
                        icon: const Icon(Icons.lock_reset, size: 20),
                        label: const Text('إرسال رابط تغيير كلمة المرور'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.orange.shade700,
                          side: BorderSide(color: Colors.orange.shade200),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                final updatedDriver = driver.copyWith(
                  name: editNameController.text.trim(),
                  phone: editPhoneController.text.trim(),
                  email: editEmailController.text.trim(),
                  vehicleNumber: editVehiclePlate,
                  status: editStatus,
                  basicSalary:
                      double.tryParse(editBasicSalaryController.text.trim()) ??
                      0.0,
                );

                try {
                  // Update driver data
                  await _firebaseService.updateDriver(
                    driver.id!,
                    updatedDriver,
                  );

                  // Handle vehicle assignment changes
                  final oldVehicle = await _firebaseService.getVehicleForDriver(driver.id!).first;

                  // If driver had a vehicle before, unassign it
                  if (oldVehicle != null && oldVehicle.id != editSelectedVehicleId) {
                    await _firebaseService.unassignDriverFromVehicle(oldVehicle.id!);
                  }

                  // If a new vehicle is selected, assign it
                  if (editSelectedVehicleId != null &&
                      (oldVehicle == null || oldVehicle.id != editSelectedVehicleId)) {
                    await _firebaseService.assignDriverToVehicle(
                      editSelectedVehicleId!,
                      driver.id!,
                      editNameController.text.trim(),
                    );
                  }

                  if (context.mounted) {
                    Navigator.pop(context, true);
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('فشل في التحديث: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('حفظ التعديلات'),
            ),
          ],
        ),
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تحديث بيانات السائق بنجاح'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteDriver(Driver driver) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف السائق: ${driver.name}؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        // أولاً: البحث عن السيارة المعينة لهذا السائق وتحريرها
        final vehicleSnapshot = await _firebaseService
            .getVehicleForDriver(driver.id!)
            .first;
        if (vehicleSnapshot != null && vehicleSnapshot.id != null) {
          await _firebaseService.unassignDriverFromVehicle(vehicleSnapshot.id!);
        }

        // ثانياً: حذف السائق
        await _firebaseService.deleteDriver(driver.id!);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم حذف السائق وتحرير السيارة بنجاح'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشل في الحذف: $e'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text(
            'إدارة السائقين',
            style: TextStyle(
              fontSize: isMobile ? 24 : 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'إضافة وإدارة بيانات السائقين',
            style: TextStyle(
              fontSize: isMobile ? 13 : 14,
              color: Colors.grey.shade600,
            ),
          ),
          SizedBox(height: isMobile ? 20 : 30),

          // Add Driver Form (للمدراء فقط)
          if (_currentUser?.canManageDrivers ?? false) ...[
            _buildAddDriverSection(isMobile),
            SizedBox(height: isMobile ? 20 : 30),
          ],

          // Drivers List
          _buildDriversListSection(isMobile),
        ],
      ),
    );
  }

  Widget _buildAddDriverSection(bool isMobile) {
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
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryPink.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.person_add_rounded,
                      color: AppColors.primaryPink,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Flexible(
                    child: Text(
                      'إضافة سائق جديد',
                      style: TextStyle(
                        fontSize: isMobile ? 18 : 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: isMobile ? 16 : 24),

              // تصميم عمودي للموبايل
              if (isMobile) ...[
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم السائق',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) => value?.isEmpty == true ? 'مطلوب' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value?.isEmpty == true) return 'مطلوب';
                    if (!value!.contains('@')) return 'بريد غير صالح';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    labelText: 'كلمة المرور',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  obscureText: true,
                  validator: (value) {
                    if (value?.isEmpty == true) return 'مطلوب';
                    if (value!.length < 6) {
                      return 'يجب أن تكون 6 أحرف على الأقل';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) => value?.isEmpty == true ? 'مطلوب' : null,
                ),
                const SizedBox(height: 16),
                // Vehicle Selection Dropdown
                StreamBuilder<List<Vehicle>>(
                  stream: _firebaseService.getUnassignedVehiclesStream(),
                  builder: (context, snapshot) {
                    final vehicles = snapshot.data ?? [];
                    // التحقق من أن القيمة المختارة موجودة في القائمة
                    final validSelectedId =
                        _selectedVehicleId != null &&
                            vehicles.any((v) => v.id == _selectedVehicleId)
                        ? _selectedVehicleId
                        : null;
                    // تحديث القيمة المختارة إذا لم تعد صالحة
                    if (_selectedVehicleId != validSelectedId) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        setState(() {
                          _selectedVehicleId = validSelectedId;
                          if (validSelectedId == null) {
                            _selectedVehiclePlate = null;
                          }
                        });
                      });
                    }
                    return DropdownButtonFormField<String?>(
                      value: validSelectedId,
                      decoration: const InputDecoration(
                        labelText: 'اختر سيارة (اختياري)',
                        prefixIcon: Icon(Icons.directions_car_outlined),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('بدون سيارة'),
                        ),
                        ...vehicles.map(
                          (vehicle) => DropdownMenuItem<String?>(
                            value: vehicle.id,
                            child: Text(
                              '${vehicle.plateNumber} - ${vehicle.vehicleType} ${vehicle.model}',
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedVehicleId = value;
                          if (value != null) {
                            final selectedVehicle = vehicles.firstWhere(
                              (v) => v.id == value,
                            );
                            _selectedVehiclePlate = selectedVehicle.plateNumber;
                            _vehicleNumberController.text =
                                selectedVehicle.plateNumber;
                          } else {
                            _selectedVehiclePlate = null;
                            _vehicleNumberController.clear();
                          }
                        });
                      },
                      hint: vehicles.isEmpty
                          ? const Text('لا توجد سيارات متاحة')
                          : null,
                    );
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _basicSalaryController,
                  decoration: const InputDecoration(
                    labelText: 'الراتب الأساسي',
                    prefixIcon: Icon(Icons.monetization_on_outlined),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) => value?.isEmpty == true ? 'مطلوب' : null,
                ),
              ] else ...[
                // تصميم أفقي لسطح المكتب
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'اسم السائق',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (value) =>
                            value?.isEmpty == true ? 'مطلوب' : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'رقم الهاتف',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: (value) =>
                            value?.isEmpty == true ? 'مطلوب' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'البريد الإلكتروني',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value?.isEmpty == true) return 'مطلوب';
                          if (!value!.contains('@')) return 'بريد غير صالح';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _passwordController,
                        decoration: const InputDecoration(
                          labelText: 'كلمة المرور',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        obscureText: true,
                        validator: (value) {
                          if (value?.isEmpty == true) return 'مطلوب';
                          if (value!.length < 6) {
                            return 'يجب أن تكون 6 أحرف على الأقل';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    // Vehicle Selection Dropdown
                    Expanded(
                      child: StreamBuilder<List<Vehicle>>(
                        stream: _firebaseService.getUnassignedVehiclesStream(),
                        builder: (context, snapshot) {
                          final vehicles = snapshot.data ?? [];
                          // التحقق من أن القيمة المختارة موجودة في القائمة
                          final validSelectedId =
                              _selectedVehicleId != null &&
                                  vehicles.any(
                                    (v) => v.id == _selectedVehicleId,
                                  )
                              ? _selectedVehicleId
                              : null;
                          // تحديث القيمة المختارة إذا لم تعد صالحة
                          if (_selectedVehicleId != validSelectedId) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              setState(() {
                                _selectedVehicleId = validSelectedId;
                                if (validSelectedId == null) {
                                  _selectedVehiclePlate = null;
                                }
                              });
                            });
                          }
                          return DropdownButtonFormField<String?>(
                            value: validSelectedId,
                            decoration: const InputDecoration(
                              labelText: 'اختر سيارة (اختياري)',
                              prefixIcon: Icon(Icons.directions_car_outlined),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('بدون سيارة'),
                              ),
                              ...vehicles.map(
                                (vehicle) => DropdownMenuItem<String?>(
                                  value: vehicle.id,
                                  child: Text(
                                    '${vehicle.plateNumber} - ${vehicle.vehicleType} ${vehicle.model}',
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _selectedVehicleId = value;
                                if (value != null) {
                                  final selectedVehicle = vehicles.firstWhere(
                                    (v) => v.id == value,
                                  );
                                  _selectedVehiclePlate =
                                      selectedVehicle.plateNumber;
                                  _vehicleNumberController.text =
                                      selectedVehicle.plateNumber;
                                } else {
                                  _selectedVehiclePlate = null;
                                  _vehicleNumberController.clear();
                                }
                              });
                            },
                            hint: vehicles.isEmpty
                                ? const Text('لا توجد سيارات متاحة')
                                : null,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _basicSalaryController,
                        decoration: const InputDecoration(
                          labelText: 'الراتب الأساسي',
                          prefixIcon: Icon(Icons.monetization_on_outlined),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (value) =>
                            value?.isEmpty == true ? 'مطلوب' : null,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'الحالة',
                  prefixIcon: Icon(Icons.toggle_on_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 'active', child: Text('نشط')),
                  DropdownMenuItem(value: 'inactive', child: Text('غير نشط')),
                ],
                onChanged: (value) {
                  setState(() => _selectedStatus = value!);
                },
              ),
              SizedBox(height: isMobile ? 16 : 24),

              // أزرار عمودية للموبايل
              if (isMobile) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _addDriver,
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('إضافة السائق'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPink,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _clearForm,
                    icon: const Icon(Icons.refresh, size: 20),
                    label: const Text('إعادة تعيين'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(color: Colors.grey.shade300),
                      foregroundColor: Colors.grey.shade700,
                    ),
                  ),
                ),
              ] else ...[
                // أزرار أفقية لسطح المكتب
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _addDriver,
                        icon: const Icon(Icons.add, size: 20),
                        label: const Text('إضافة السائق'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryPink,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _clearForm,
                        icon: const Icon(Icons.refresh, size: 20),
                        label: const Text('إعادة تعيين'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(color: Colors.grey.shade300),
                          foregroundColor: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveFilterChip() {
    final isActiveFilter = _statusFilter == 'active';
    final color = isActiveFilter
        ? const Color(0xFF10B981)
        : const Color(0xFFEF4444);
    final label = isActiveFilter
        ? 'عرض السائقين النشطين فقط'
        : 'عرض السائقين غير النشطين فقط';
    final icon = isActiveFilter
        ? Icons.check_circle_rounded
        : Icons.cancel_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => setState(() => _statusFilter = null),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(2.0),
              child: Icon(Icons.close_rounded, color: color, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriversListSection(bool isMobile) {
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
            // تصميم عمودي للموبايل
            if (isMobile) ...[
              Text(
                'قائمة السائقين',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'بحث...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) {
                  setState(() => _isSearching = value.isNotEmpty);
                },
              ),
            ] else ...[
              // تصميم أفقي لسطح المكتب
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'قائمة السائقين',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(
                    width: 250,
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'بحث...',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (value) {
                        setState(() => _isSearching = value.isNotEmpty);
                      },
                    ),
                  ),
                ],
              ),
            ],
            SizedBox(height: isMobile ? 16 : 20),
            if (_statusFilter != null) ...[
              _buildActiveFilterChip(),
              const SizedBox(height: 16),
            ],
            StreamBuilder<List<Driver>>(
              stream: _isSearching
                  ? _firebaseService.searchDrivers(_searchController.text)
                  : _firebaseService.getDriversStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Text('حدث خطأ: ${snapshot.error}'),
                    ),
                  );
                }

                final allDrivers = snapshot.data ?? [];
                final drivers = _statusFilter == null
                    ? allDrivers
                    : allDrivers
                          .where((d) => d.status == _statusFilter)
                          .toList();

                if (drivers.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(48.0),
                      child: Column(
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 64,
                            color: Colors.grey.shade300,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'لا يوجد سائقين حالياً',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (isMobile) {
                  // Use ListView for mobile to allow dynamic height
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: drivers.length,
                    itemBuilder: (context, index) {
                      final driver = drivers[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: _buildSquareDriverCard(driver, context),
                      );
                    },
                  );
                } else {
                  // Use Wrap for desktop to allow dynamic height
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: drivers.map((driver) {
                      return SizedBox(
                        width: 220,
                        child: _buildSquareDriverCard(driver, context),
                      );
                    }).toList(),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSquareDriverCard(Driver driver, BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          const SizedBox(height: 16),
          // 1. Avatar and Status
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: driver.status == 'active'
                        ? const Color(0xFF10B981).withValues(alpha: 0.3)
                        : const Color(0xFFEF4444).withValues(alpha: 0.3),
                    width: 3,
                  ),
                ),
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: driver.status == 'active'
                      ? const Color(0xFF10B981).withValues(alpha: 0.1)
                      : const Color(0xFFEF4444).withValues(alpha: 0.1),
                  child: Text(
                    driver.name[0].toUpperCase(),
                    style: TextStyle(
                      color: driver.status == 'active'
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444),
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 2. Driver Info
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Column(
              children: [
                Text(
                  driver.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  driver.phone,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  driver.vehicleNumber,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // 3. Horizontal Action Buttons with elegant styling
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 12.0,
            ),
            child: Column(
              children: [
                _buildActionButton(
                  context,
                  label: 'عمل اضافي',
                  icon: Icons.more_time_outlined,
                  color: AppColors.primaryPink,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            DriverDetailsScreen(driver: driver),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildActionButton(
                  context,
                  label: 'التقارير',
                  icon: Icons.assessment_outlined,
                  color: const Color(0xFF9C27B0),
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
                const SizedBox(height: 8),
                _buildActionButton(
                  context,
                  label: 'إضافة استقطاع',
                  icon: Icons.remove_circle_outline,
                  color: const Color(0xFFFF5722),
                  onTap: () => _showAddDeductionDialog(driver),
                ),
                if (_currentUser?.canManageDrivers ?? false) ...[
                  const SizedBox(height: 8),
                  _buildActionButton(
                    context,
                    label: 'تعديل',
                    icon: Icons.edit_outlined,
                    color: const Color(0xFF10B981),
                    onTap: () => _showEditDialog(driver),
                  ),
                  const SizedBox(height: 8),
                  // Change Password Button on Card - Always Visible
                  _buildActionButton(
                    context,
                    label: 'كلمة المرور',
                    icon: Icons.lock_reset_outlined,
                    color: Colors.orange.shade700,
                    onTap: () async {
                      if (driver.email == null || driver.email!.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'يجب إضافة بريد إلكتروني للسائق أولاً لتغيير كلمة المرور',
                            ),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        return;
                      }

                      final confirmReset = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('تغيير كلمة المرور'),
                          content: Text(
                            'سيتم إرسال رابط إعادة تعيين كلمة المرور إلى البريد الإلكتروني: ${driver.email}',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('إلغاء'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('إرسال'),
                            ),
                          ],
                        ),
                      );

                      if (confirmReset == true) {
                        try {
                          await _authService.resetPassword(driver.email!);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'تم إرسال رابط إعادة التعيين بنجاح',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('فشل في الإرسال: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  _buildActionButton(
                    context,
                    label: 'حذف',
                    icon: Icons.delete_outline,
                    color: const Color(0xFFEF4444),
                    onTap: () => _deleteDriver(driver),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddDeductionDialog(Driver driver) async {
    final countController = TextEditingController();
    final customAmountController = TextEditingController();
    final reasonController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    // 'day', 'hour', or 'custom'
    String deductionUnit = 'day';
    double countValue = 0.0;
    double customAmountValue = 0.0;

    final dailyRate = driver.basicSalary / 30;
    final hourlyRate = dailyRate / 10;

    Widget buildUnitButton({
      required String unit,
      required String currentUnit,
      required IconData icon,
      required String label,
      required String subtitle,
      required bool isFirst,
      required bool isLast,
      required VoidCallback onTap,
    }) {
      final isSelected = currentUnit == unit;
      final color = unit == 'custom'
          ? const Color(0xFF7C3AED)
          : const Color(0xFFFF5722);
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? color : Colors.grey.shade100,
              borderRadius: BorderRadius.horizontal(
                right: isFirst ? const Radius.circular(12) : Radius.zero,
                left: isLast ? const Radius.circular(12) : Radius.zero,
              ),
              border: Border.all(
                color: isSelected ? color : Colors.grey.shade300,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  color: isSelected ? Colors.white : Colors.grey.shade600,
                  size: 20,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey.shade700,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: isSelected ? Colors.white70 : Colors.grey.shade500,
                    fontSize: 10,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final calculatedAmount = deductionUnit == 'day'
              ? countValue * dailyRate
              : deductionUnit == 'hour'
                  ? countValue * hourlyRate
                  : customAmountValue;

          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF5722).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.remove_circle_outline,
                    color: Color(0xFFFF5722),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'إضافة خصم',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 8),
                    // Driver name & salary (read-only)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.person_outline, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              driver.name,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            'الراتب: ${driver.basicSalary.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Date picker
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                          builder: (context, child) => Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: Color(0xFFFF5722),
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today, size: 20),
                            const SizedBox(width: 12),
                            Text(
                              DateFormat('yyyy-MM-dd').format(selectedDate),
                              style: const TextStyle(fontSize: 16),
                            ),
                            const Spacer(),
                            Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Deduction type selector (يوم / ساعة / مبلغ آخر)
                    Row(
                      children: [
                        buildUnitButton(
                          unit: 'day',
                          currentUnit: deductionUnit,
                          icon: Icons.today_outlined,
                          label: 'خصم يوم',
                          subtitle: '${dailyRate.toStringAsFixed(1)} / يوم',
                          isFirst: true,
                          isLast: false,
                          onTap: () => setDialogState(() {
                            deductionUnit = 'day';
                            countController.clear();
                            customAmountController.clear();
                            countValue = 0.0;
                            customAmountValue = 0.0;
                          }),
                        ),
                        buildUnitButton(
                          unit: 'hour',
                          currentUnit: deductionUnit,
                          icon: Icons.access_time_outlined,
                          label: 'خصم ساعة',
                          subtitle: '${hourlyRate.toStringAsFixed(1)} / ساعة',
                          isFirst: false,
                          isLast: false,
                          onTap: () => setDialogState(() {
                            deductionUnit = 'hour';
                            countController.clear();
                            customAmountController.clear();
                            countValue = 0.0;
                            customAmountValue = 0.0;
                          }),
                        ),
                        buildUnitButton(
                          unit: 'custom',
                          currentUnit: deductionUnit,
                          icon: Icons.receipt_long_outlined,
                          label: 'مبلغ آخر',
                          subtitle: 'مخالفة / غيره',
                          isFirst: false,
                          isLast: true,
                          onTap: () => setDialogState(() {
                            deductionUnit = 'custom';
                            countController.clear();
                            customAmountController.clear();
                            countValue = 0.0;
                            customAmountValue = 0.0;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Input field — changes based on selected type
                    if (deductionUnit == 'day' || deductionUnit == 'hour')
                      TextFormField(
                        controller: countController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (value) {
                          setDialogState(() {
                            countValue = double.tryParse(value) ?? 0.0;
                          });
                        },
                        decoration: InputDecoration(
                          labelText: deductionUnit == 'day' ? 'عدد الأيام' : 'عدد الساعات',
                          hintText: deductionUnit == 'day' ? 'مثال: 1 أو 0.5' : 'مثال: 2 أو 5.5',
                          prefixIcon: Icon(
                            deductionUnit == 'day'
                                ? Icons.today_outlined
                                : Icons.access_time_outlined,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                      )
                    else
                      TextFormField(
                        controller: customAmountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (value) {
                          setDialogState(() {
                            customAmountValue = double.tryParse(value) ?? 0.0;
                          });
                        },
                        decoration: InputDecoration(
                          labelText: 'قيمة الخصم',
                          hintText: 'أدخل المبلغ بالجنيه',
                          prefixIcon: const Icon(Icons.attach_money_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                      ),
                    if (calculatedAmount > 0) ...[
                      const SizedBox(height: 16),
                      // Amount preview
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF5722).withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFF5722).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'إجمالي الخصم:',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${calculatedAmount.toStringAsFixed(2)} ج.م',
                              style: const TextStyle(
                                color: Color(0xFFFF5722),
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    // Reason field
                    TextFormField(
                      controller: reasonController,
                      decoration: InputDecoration(
                        labelText: 'سبب الخصم',
                        hintText: deductionUnit == 'custom'
                            ? 'مثال: مخالفة مرورية، تلف معدات...'
                            : 'مثال: غياب، تأخر...',
                        prefixIcon: const Icon(Icons.notes_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (reasonController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('يرجى إدخال سبب الخصم'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                    return;
                  }

                  double amount;
                  String unitLabel;

                  if (deductionUnit == 'custom') {
                    if (customAmountController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('يرجى إدخال قيمة الخصم'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }
                    final val = double.tryParse(customAmountController.text.trim());
                    if (val == null || val <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('يرجى إدخال مبلغ صحيح أكبر من صفر'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }
                    amount = val;
                    unitLabel = 'خصم مبلغ';
                  } else {
                    if (countController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('يرجى إدخال العدد'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }
                    final count = double.tryParse(countController.text.trim());
                    if (count == null || count <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('يرجى إدخال عدد صحيح أكبر من صفر'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }
                    amount = deductionUnit == 'day'
                        ? count * dailyRate
                        : count * hourlyRate;
                    unitLabel = deductionUnit == 'day'
                        ? 'خصم $count يوم'
                        : 'خصم $count ساعة';
                  }

                  final navigator = Navigator.of(context);
                  final scaffoldMessenger = ScaffoldMessenger.of(context);

                  try {
                    final deduction = Deduction(
                      driverId: driver.id!,
                      date: selectedDate,
                      amount: amount,
                      type: '$unitLabel - ${reasonController.text.trim()}',
                      createdAt: DateTime.now(),
                    );

                    await _firebaseService.addDeduction(deduction);
                    navigator.pop(true);
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                        content: Text('تم إضافة الخصم بنجاح'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } catch (e) {
                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                        content: Text('فشل في إضافة الخصم: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5722),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('إضافة الخصم'),
              ),
            ],
          );
        },
      ),
    );

    if (result == true && mounted) {
      // Deduction added successfully
    }
  }

  Widget _buildActionButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
