import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;
import '../core/theme/app_theme.dart';
import '../models/driver_model.dart';
import '../models/vehicle_model.dart';
import '../models/fuel_record_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  UserModel? _currentUser;
  Driver? _currentDriver;
  bool _isLoading = true;

  String _currentLocale = 'ar';

  final Map<String, Map<String, String>> _translations = {
    'ar': {
      'driver_page': 'صفحة السائق',
      'logout': 'تسجيل الخروج',
      'logout_confirm': 'هل أنت متأكد من تسجيل الخروج؟',
      'cancel': 'إلغاء',
      'add_fuel': 'إضافة وقود',
      'date': 'التاريخ',
      'quantity': 'الكمية (لتر)',
      'amount': 'المبلغ (ريال)',
      'notes': 'ملاحظات (اختياري)',
      'fill_required': 'يرجى ملء الكمية والمبلغ',
      'fuel_added': 'تم إضافة سجل الوقود بنجاح',
      'error': 'خطأ',
      'add': 'إضافة',
      'welcome': 'مرحباً بك',
      'driver': 'سائق',
      'change_password': 'تغيير كلمة المرور',
      'current_password': 'كلمة المرور الحالية',
      'enter_current_password': 'أدخل كلمة المرور الحالية',
      'new_password': 'كلمة المرور الجديدة',
      'enter_new_password': 'أدخل كلمة المرور الجديدة',
      'confirm_new_password': 'تأكيد كلمة المرور الجديدة',
      'reenter_new_password': 'أعد إدخال كلمة المرور الجديدة',
      'fill_all_fields': 'يرجى ملء جميع الحقول',
      'password_min_length': 'كلمة المرور الجديدة يجب أن تكون 6 أحرف على الأقل',
      'password_mismatch': 'كلمة المرور الجديدة غير متطابقة',
      'password_changed': 'تم تغيير كلمة المرور بنجاح',
      'password_change_failed': 'فشل في تغيير كلمة المرور',
      'change': 'تغيير',
      'your_vehicle': 'سيارتك',
      'active': 'نشط',
      'inactive': 'غير نشط',
      'type': 'النوع',
      'model': 'الموديل',
      'year': 'سنة الصنع',
      'color': 'اللون',
      'fuel_records': 'سجلات الوقود',
      'no_vehicle_assigned': 'لم يتم تعيين سيارة لك حتى الآن',
      'contact_admin_vehicle': 'يرجى التواصل مع المسؤول لتعيين سيارة لك',
      'no_driver_data': 'لم يتم العثور على بيانات السائق',
      'contact_admin_verify': 'يرجى التواصل مع المسؤول للتحقق من حسابك',
      'liter': 'لتر',
      'riyal': 'ريال',
      'no_fuel_records': 'لا توجد سجلات وقود',
    },
    'en': {
      'driver_page': 'Driver Page',
      'logout': 'Logout',
      'logout_confirm': 'Are you sure you want to logout?',
      'cancel': 'Cancel',
      'add_fuel': 'Add Fuel',
      'date': 'Date',
      'quantity': 'Quantity (Liters)',
      'amount': 'Amount (Riyal)',
      'notes': 'Notes (Optional)',
      'fill_required': 'Please fill quantity and amount',
      'fuel_added': 'Fuel record added successfully',
      'error': 'Error',
      'add': 'Add',
      'welcome': 'Welcome',
      'driver': 'Driver',
      'change_password': 'Change Password',
      'current_password': 'Current Password',
      'enter_current_password': 'Enter current password',
      'new_password': 'New Password',
      'enter_new_password': 'Enter new password',
      'confirm_new_password': 'Confirm New Password',
      'reenter_new_password': 'Re-enter new password',
      'fill_all_fields': 'Please fill all fields',
      'password_min_length': 'New password must be at least 6 characters',
      'password_mismatch': 'New password does not match',
      'password_changed': 'Password changed successfully',
      'password_change_failed': 'Failed to change password',
      'change': 'Change',
      'your_vehicle': 'Your Vehicle',
      'active': 'Active',
      'inactive': 'Inactive',
      'type': 'Type',
      'model': 'Model',
      'year': 'Year',
      'color': 'Color',
      'fuel_records': 'Fuel Records',
      'no_vehicle_assigned': 'No vehicle assigned to you yet',
      'contact_admin_vehicle': 'Please contact admin to assign a vehicle',
      'no_driver_data': 'Driver data not found',
      'contact_admin_verify': 'Please contact admin to verify your account',
      'liter': 'Liters',
      'riyal': 'SAR',
      'no_fuel_records': 'No fuel records found',
    },
    'ur': {
      'driver_page': 'ڈرائیور صفحہ',
      'logout': 'لاگ آؤٹ',
      'logout_confirm': 'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟',
      'cancel': 'منسوخ کریں',
      'add_fuel': 'ایندھن شامل کریں',
      'date': 'تاریخ',
      'quantity': 'مقدار (لیٹر)',
      'amount': 'رقم (ریال)',
      'notes': 'نوٹس (اختیاری)',
      'fill_required': 'براہ کرم مقدار اور رقم پُر کریں',
      'fuel_added': 'ایندھن کا ریکارڈ کامیابی سے شامل کیا گیا',
      'error': 'غلطی',
      'add': 'شامل کریں',
      'welcome': 'خوش آمدید',
      'driver': 'ڈرائیور',
      'change_password': 'پاس ورڈ تبدیل کریں',
      'current_password': 'موجودہ پاس ورڈ',
      'enter_current_password': 'موجودہ پاس ورڈ درج کریں',
      'new_password': 'نیا پاس ورڈ',
      'enter_new_password': 'نیا پاس ورڈ درج کریں',
      'confirm_new_password': 'نئے پاس ورڈ کی تصدیق کریں',
      'reenter_new_password': 'نیا پاس ورڈ دوبارہ درج کریں',
      'fill_all_fields': 'براہ کرم تمام خانے پُر کریں',
      'password_min_length': 'نیا پاس ورڈ کم از کم 6 حروف کا ہونا چاہیے',
      'password_mismatch': 'نیا پاس ورڈ مماثل نہیں ہے',
      'password_changed': 'پاس ورڈ کامیابی سے تبدیل ہو گیا',
      'password_change_failed': 'پاس ورڈ تبدیل کرنے میں ناکامی',
      'change': 'تبدیل کریں',
      'your_vehicle': 'آپ کی گاڑی',
      'active': 'فعال',
      'inactive': 'غیر فعال',
      'type': 'قسم',
      'model': 'ماڈل',
      'year': 'سال',
      'color': 'رنگ',
      'fuel_records': 'ایندھن ریکارڈ',
      'no_vehicle_assigned': 'ابھی تک آپ کو کوئی گاڑی تفویض نہیں کی گئی',
      'contact_admin_vehicle': 'گاڑی تفویض کرنے کے لیے منتظم سے رابطہ کریں',
      'no_driver_data': 'ڈرائیور کا ڈیٹا نہیں ملا',
      'contact_admin_verify': 'اپنے اکاؤنٹ کی تصدیق کے لیے منتظم سے رابطہ کریں',
      'liter': 'لیٹر',
      'riyal': 'ریال',
      'no_fuel_records': 'ایندھن کا کوئی ریکارڈ نہیں ملا',
    },
  };

  String _t(String key) {
    return _translations[_currentLocale]?[key] ?? key;
  }

  void _changeLanguage(String locale) {
    setState(() {
      _currentLocale = locale;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final user = _authService.currentUser;
      if (user != null) {
        final userData = await _authService.getUserData(user.uid);
        final driverData = await _firebaseService.getDriverByUserId(user.uid);
        setState(() {
          _currentUser = userData;
          _currentDriver = driverData;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: _currentLocale == 'en'
            ? ui.TextDirection.ltr
            : ui.TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.cardBackground,
          surfaceTintColor: AppColors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xlarge),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: const Icon(Icons.logout, color: AppColors.error),
              ),
              const SizedBox(width: 12),
              Text(_t('logout'), style: AppTextStyles.heading3),
            ],
          ),
          content: Text(_t('logout_confirm'), style: AppTextStyles.bodyMedium),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                _t('cancel'),
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
              ),
              child: Text(_t('logout')),
            ),
          ],
        ),
      ),
    );

    if (confirm == true) {
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;

    await showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: _currentLocale == 'en'
            ? ui.TextDirection.ltr
            : ui.TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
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
                    color: AppColors.primaryPink.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.lock_outline,
                    color: AppColors.primaryPink,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _t('change_password'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 350,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 8),
                    // Current Password
                    Align(
                      alignment: _currentLocale == 'en'
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      child: Text(
                        _t('current_password'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: currentPasswordController,
                      obscureText: obscureCurrent,
                      decoration: InputDecoration(
                        hintText: _t('enter_current_password'),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureCurrent
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setDialogState(
                              () => obscureCurrent = !obscureCurrent,
                            );
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // New Password
                    Align(
                      alignment: _currentLocale == 'en'
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      child: Text(
                        _t('new_password'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: newPasswordController,
                      obscureText: obscureNew,
                      decoration: InputDecoration(
                        hintText: _t('enter_new_password'),
                        prefixIcon: const Icon(Icons.lock_reset),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureNew
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setDialogState(() => obscureNew = !obscureNew);
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Confirm Password
                    Align(
                      alignment: _currentLocale == 'en'
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      child: Text(
                        _t('confirm_new_password'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: confirmPasswordController,
                      obscureText: obscureConfirm,
                      decoration: InputDecoration(
                        hintText: _t('reenter_new_password'),
                        prefixIcon: const Icon(Icons.lock_reset),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureConfirm
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setDialogState(
                              () => obscureConfirm = !obscureConfirm,
                            );
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  _t('cancel'),
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  // Validation
                  if (currentPasswordController.text.isEmpty ||
                      newPasswordController.text.isEmpty ||
                      confirmPasswordController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(_t('fill_all_fields')),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  if (newPasswordController.text.length < 6) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(_t('password_min_length')),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  if (newPasswordController.text !=
                      confirmPasswordController.text) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(_t('password_mismatch')),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  try {
                    await _authService.changePassword(
                      currentPassword: currentPasswordController.text,
                      newPassword: newPasswordController.text,
                    );
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(_t('password_changed')),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${_t('password_change_failed')}: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPink,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(_t('change')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddFuelDialog(Vehicle vehicle) {
    final quantityController = TextEditingController();
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: _currentLocale == 'en'
            ? ui.TextDirection.ltr
            : ui.TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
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
                    color: AppColors.primaryPink.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.local_gas_station,
                    color: AppColors.primaryPink,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _t('add_fuel'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 350,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Date Picker
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.calendar_today,
                        color: AppColors.primaryPink,
                      ),
                      title: Text(_t('date')),
                      subtitle: Text(
                        DateFormat('yyyy-MM-dd').format(selectedDate),
                      ),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (date != null) {
                          setDialogState(() => selectedDate = date);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: quantityController,
                      decoration: InputDecoration(
                        labelText: _t('quantity'),
                        prefixIcon: const Icon(Icons.water_drop_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: amountController,
                      decoration: InputDecoration(
                        labelText: _t('amount'),
                        prefixIcon: const Icon(Icons.attach_money),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: notesController,
                      decoration: InputDecoration(
                        labelText: _t('notes'),
                        prefixIcon: const Icon(Icons.notes),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  _t('cancel'),
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (quantityController.text.isEmpty ||
                      amountController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(_t('fill_required')),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final fuelRecord = FuelRecord(
                    id: '', // Will be set by Firestore
                    vehicleId: vehicle.id!,
                    vehiclePlateNumber: vehicle.plateNumber,
                    quantity: double.tryParse(quantityController.text) ?? 0,
                    amount: double.tryParse(amountController.text) ?? 0,
                    date: selectedDate,
                    notes: notesController.text.isEmpty
                        ? null
                        : notesController.text,
                    createdAt: DateTime.now(),
                  );

                  try {
                    await _firebaseService.addFuelRecord(fuelRecord);
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(_t('fuel_added')),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${_t('error')}: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPink,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(_t('add')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _currentLocale == 'en'
          ? ui.TextDirection.ltr
          : ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: AppGradients.pinkGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.local_shipping,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(_t('driver_page'), style: AppTextStyles.heading3),
            ],
          ),
          backgroundColor: AppColors.cardBackground,
          elevation: 0,
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.language, color: AppColors.primaryPink),
              tooltip: 'Change Language',
              onSelected: _changeLanguage,
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'ar',
                  child: Text('العربية'),
                ),
                const PopupMenuItem<String>(
                  value: 'en',
                  child: Text('English'),
                ),
                const PopupMenuItem<String>(value: 'ur', child: Text('اردو')),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.logout_outlined),
              onPressed: _handleLogout,
              tooltip: _t('logout'),
              color: AppColors.error,
            ),
          ],
        ),
        body: _isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: AppGradients.primaryGradient,
                        borderRadius: BorderRadius.circular(AppRadius.large),
                      ),
                      child: const Icon(
                        Icons.local_shipping,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const CircularProgressIndicator(
                      color: AppColors.primaryPink,
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome Card
                    _buildWelcomeCard(),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _showChangePasswordDialog,
                        icon: const Icon(Icons.lock_reset),
                        label: Text(_t('change_password')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryPink,
                          side: const BorderSide(color: AppColors.primaryPink),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Vehicle Section
                    if (_currentDriver != null)
                      StreamBuilder<Vehicle?>(
                        stream: _firebaseService.getVehicleForDriver(
                          _currentDriver!.id!,
                        ),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primaryPink,
                              ),
                            );
                          }

                          final vehicle = snapshot.data;

                          if (vehicle == null) {
                            return _buildNoVehicleCard();
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildVehicleCard(vehicle),
                              const SizedBox(height: 24),
                              _buildFuelSection(vehicle),
                            ],
                          );
                        },
                      )
                    else
                      _buildNoDriverCard(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppGradients.primaryGradient,
        borderRadius: BorderRadius.circular(AppRadius.xlarge),
        boxShadow: AppShadows.coloredShadow(AppColors.primaryPink),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t('welcome'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _currentUser?.name ?? _currentDriver?.name ?? _t('driver'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppRadius.circular),
                  ),
                  child: Text(
                    _t('driver'),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppRadius.large),
            ),
            child: const Icon(Icons.person, size: 40, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildNoVehicleCard() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xlarge),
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
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.car_crash_outlined,
              size: 48,
              color: AppColors.warning,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _t('no_vehicle_assigned'),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _t('contact_admin_vehicle'),
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNoDriverCard() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xlarge),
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
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline,
              size: 48,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _t('no_driver_data'),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _t('contact_admin_verify'),
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleCard(Vehicle vehicle) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xlarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: AppGradients.pinkGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.directions_car,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _t('your_vehicle'),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      vehicle.plateNumber,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: vehicle.status == 'active'
                      ? AppColors.success.withValues(alpha: 0.1)
                      : AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.circular),
                ),
                child: Text(
                  vehicle.status == 'active' ? _t('active') : _t('inactive'),
                  style: TextStyle(
                    color: vehicle.status == 'active'
                        ? AppColors.success
                        : AppColors.error,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 32),
          // Vehicle Details Grid
          Row(
            children: [
              Expanded(
                child: _buildDetailItem(
                  icon: Icons.car_repair,
                  label: _t('type'),
                  value: vehicle.vehicleType,
                ),
              ),
              Expanded(
                child: _buildDetailItem(
                  icon: Icons.style,
                  label: _t('model'),
                  value: vehicle.model,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildDetailItem(
                  icon: Icons.calendar_today,
                  label: _t('year'),
                  value: vehicle.year.toString(),
                ),
              ),
              Expanded(
                child: _buildDetailItem(
                  icon: Icons.palette,
                  label: _t('color'),
                  value: vehicle.color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryPink.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppColors.primaryPink),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFuelSection(Vehicle vehicle) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xlarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.local_gas_station,
                        color: AppColors.warning,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        _t('fuel_records'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _showAddFuelDialog(vehicle),
                icon: const Icon(Icons.add, size: 18),
                label: Text(_t('add_fuel')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPink,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  minimumSize: const Size(0, 40),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Fuel Records List
          StreamBuilder<List<FuelRecord>>(
            stream: _firebaseService.getFuelRecordsForVehicle(vehicle.id!),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(
                      color: AppColors.primaryPink,
                    ),
                  ),
                );
              }

              final records = snapshot.data ?? [];

              if (records.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.local_gas_station_outlined,
                        size: 48,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _t('no_fuel_records'),
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              }

              // Show only last 5 records
              final recentRecords = records.take(5).toList();

              return Column(
                children: recentRecords.map((record) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.local_gas_station,
                            size: 16,
                            color: AppColors.warning,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${record.quantity} ${_t('liter')}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                DateFormat('yyyy-MM-dd').format(record.date),
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${record.amount.toStringAsFixed(0)} ${_t('riyal')}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryPink,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
