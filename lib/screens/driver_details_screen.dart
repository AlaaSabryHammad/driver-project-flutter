import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/driver_model.dart';
import '../models/work_record_model.dart';
import '../services/firebase_service.dart';

class DriverDetailsScreen extends StatefulWidget {
  final Driver driver;

  const DriverDetailsScreen({super.key, required this.driver});

  @override
  State<DriverDetailsScreen> createState() => _DriverDetailsScreenState();
}

class _DriverDetailsScreenState extends State<DriverDetailsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final _overtimeController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _hasBreakfast = false;
  bool _hasLunch = false;

  @override
  void dispose() {
    _overtimeController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primaryPink),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _clearForm() {
    setState(() {
      _overtimeController.clear();
      _hasBreakfast = false;
      _hasLunch = false;
      _selectedDate = DateTime.now();
    });
  }

  Future<void> _saveWorkRecord() async {
    final overtimeHours = double.tryParse(_overtimeController.text) ?? 0.0;

    if (overtimeHours == 0 && !_hasBreakfast && !_hasLunch) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء إضافة ساعات عمل إضافي أو وجبة واحدة على الأقل'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final workRecord = WorkRecord(
      driverId: widget.driver.id!,
      date: _selectedDate,
      overtimeHours: overtimeHours,
      hasBreakfast: _hasBreakfast,
      hasLunch: _hasLunch,
      createdAt: DateTime.now(),
    );

    try {
      await _firebaseService.addWorkRecord(workRecord);
      _clearForm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ سجل العمل بنجاح'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل في حفظ السجل: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _editWorkRecord(WorkRecord record) async {
    final overtimeController = TextEditingController(
      text: record.overtimeHours > 0 ? record.overtimeHours.toString() : '',
    );
    DateTime editDate = record.date;
    bool editBreakfast = record.hasBreakfast;
    bool editLunch = record.hasLunch;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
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
                  Icons.edit_outlined,
                  color: AppColors.primaryPink,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'تعديل السجل',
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
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: editDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                        builder: (context, child) => Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: AppColors.primaryPink,
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) {
                        setDialogState(() => editDate = picked);
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            color: AppColors.primaryPink,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'التاريخ: ${DateFormat('yyyy-MM-dd').format(editDate)}',
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.grey.shade800,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: overtimeController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'ساعات العمل الإضافي',
                      prefixIcon: const Icon(Icons.access_time_rounded),
                      hintText: '0.0',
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
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => setDialogState(
                            () => editBreakfast = !editBreakfast,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 8,
                            ),
                            decoration: BoxDecoration(
                              color: editBreakfast
                                  ? AppColors.primaryPink.withValues(alpha: 0.05)
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: editBreakfast
                                    ? AppColors.primaryPink
                                    : Colors.grey.shade200,
                                width: 2,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.free_breakfast_outlined,
                                  color: editBreakfast
                                      ? AppColors.primaryPink
                                      : Colors.grey.shade400,
                                  size: 28,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'فطور',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: editBreakfast
                                        ? AppColors.primaryPink
                                        : Colors.grey.shade500,
                                  ),
                                ),
                                if (editBreakfast)
                                  Icon(
                                    Icons.check_circle,
                                    color: AppColors.primaryPink,
                                    size: 14,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () =>
                              setDialogState(() => editLunch = !editLunch),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 8,
                            ),
                            decoration: BoxDecoration(
                              color: editLunch
                                  ? AppColors.primaryPink.withValues(alpha: 0.05)
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: editLunch
                                    ? AppColors.primaryPink
                                    : Colors.grey.shade200,
                                width: 2,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.lunch_dining_outlined,
                                  color: editLunch
                                      ? AppColors.primaryPink
                                      : Colors.grey.shade400,
                                  size: 28,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'غذاء',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: editLunch
                                        ? AppColors.primaryPink
                                        : Colors.grey.shade500,
                                  ),
                                ),
                                if (editLunch)
                                  Icon(
                                    Icons.check_circle,
                                    color: AppColors.primaryPink,
                                    size: 14,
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
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                final hours =
                    double.tryParse(overtimeController.text.trim()) ?? 0.0;
                if (hours == 0 && !editBreakfast && !editLunch) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'الرجاء إضافة ساعات عمل إضافي أو وجبة واحدة على الأقل',
                      ),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                final updated = record.copyWith(
                  date: editDate,
                  overtimeHours: hours,
                  hasBreakfast: editBreakfast,
                  hasLunch: editLunch,
                );
                try {
                  await _firebaseService.updateWorkRecord(record.id!, updated);
                  if (context.mounted) Navigator.pop(context, true);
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
                backgroundColor: AppColors.primaryPink,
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
          content: Text('تم تحديث السجل بنجاح'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteWorkRecord(WorkRecord record) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذا السجل؟'),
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
        await _firebaseService.deleteWorkRecord(record.id!);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم حذف السجل بنجاح'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشل في الحذف: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.driver.name),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildDriverInfoCard(isMobile),
              SizedBox(height: isMobile ? 16 : 24),
              _buildAddWorkRecordSection(isMobile),
              SizedBox(height: isMobile ? 16 : 24),
              _buildWorkRecordsListSection(isMobile),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDriverInfoCard(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isMobile ? 16 : 24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Row(
        children: [
          Container(
            width: isMobile ? 60 : 80,
            height: isMobile ? 60 : 80,
            decoration: BoxDecoration(
              color: AppColors.primaryPink.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                widget.driver.name[0].toUpperCase(),
                style: TextStyle(
                  color: AppColors.primaryPink,
                  fontWeight: FontWeight.bold,
                  fontSize: isMobile ? 24 : 32,
                ),
              ),
            ),
          ),
          SizedBox(width: isMobile ? 12 : 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.driver.name,
                  style: TextStyle(
                    fontSize: isMobile ? 16 : 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: isMobile ? 6 : 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 8 : 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: widget.driver.status == 'active'
                            ? AppColors.success.withValues(alpha: 0.1)
                            : AppColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.driver.status == 'active' ? 'نشط' : 'غير نشط',
                        style: TextStyle(
                          color: widget.driver.status == 'active'
                              ? AppColors.success
                              : AppColors.error,
                          fontWeight: FontWeight.bold,
                          fontSize: isMobile ? 10 : 12,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 8 : 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.indigo.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.monetization_on,
                            size: isMobile ? 12 : 14,
                            color: Colors.indigo,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'الراتب: ${widget.driver.basicSalary}',
                            style: TextStyle(
                              color: Colors.indigo,
                              fontWeight: FontWeight.bold,
                              fontSize: isMobile ? 10 : 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isMobile ? 8 : 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.phone_outlined,
                          size: isMobile ? 14 : 16,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            widget.driver.phone,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: isMobile ? 12 : 14,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (isMobile) const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.local_shipping_outlined,
                          size: isMobile ? 14 : 16,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            widget.driver.vehicleNumber,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: isMobile ? 12 : 14,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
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

  Widget _buildAddWorkRecordSection(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isMobile ? 16 : 24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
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
                  padding: EdgeInsets.all(isMobile ? 6 : 8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPink.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primaryPink,
                    size: isMobile ? 20 : 24,
                  ),
                ),
                SizedBox(width: isMobile ? 8 : 12),
                Text(
                  'تسجيل عمل يومي',
                  style: TextStyle(
                    fontSize: isMobile ? 15 : 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 24),
            // Date Picker
            InkWell(
              onTap: () => _selectDate(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: EdgeInsets.all(isMobile ? 12 : 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      color: AppColors.primaryPink,
                      size: isMobile ? 18 : 20,
                    ),
                    SizedBox(width: isMobile ? 8 : 12),
                    Flexible(
                      child: Text(
                        'التاريخ: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}',
                        style: TextStyle(
                          fontSize: isMobile ? 13 : 16,
                          color: Colors.grey.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: isMobile ? 12 : 16),
            // Overtime Hours
            TextField(
              controller: _overtimeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'عدد ساعات العمل الإضافي',
                prefixIcon: Icon(Icons.access_time_rounded),
                hintText: '0.0',
              ),
            ),
            SizedBox(height: isMobile ? 16 : 20),
            // Meals Section
            Text(
              'الوجبات',
              style: TextStyle(
                fontSize: isMobile ? 14 : 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: isMobile ? 8 : 12),
            Row(
              children: [
                Expanded(
                  child: _buildMealCard(
                    icon: Icons.free_breakfast_outlined,
                    label: 'فطور',
                    value: _hasBreakfast,
                    isMobile: isMobile,
                    onChanged: (value) {
                      setState(() => _hasBreakfast = value);
                    },
                  ),
                ),
                SizedBox(width: isMobile ? 12 : 16),
                Expanded(
                  child: _buildMealCard(
                    icon: Icons.lunch_dining_outlined,
                    label: 'غذاء',
                    value: _hasLunch,
                    isMobile: isMobile,
                    onChanged: (value) {
                      setState(() => _hasLunch = value);
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 24),
            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saveWorkRecord,
                icon: Icon(Icons.save_outlined, size: isMobile ? 18 : 22),
                label: Text(
                  'حفظ السجل',
                  style: TextStyle(fontSize: isMobile ? 15 : 16, height: 1.4),
                ),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    vertical: isMobile ? 18 : 20,
                    horizontal: 20,
                  ),
                  minimumSize: Size(double.infinity, isMobile ? 54 : 58),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealCard({
    required IconData icon,
    required String label,
    required bool value,
    required bool isMobile,
    required Function(bool) onChanged,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: isMobile ? 12 : 16,
          horizontal: isMobile ? 8 : 12,
        ),
        decoration: BoxDecoration(
          color: value
              ? AppColors.primaryPink.withValues(alpha: 0.05)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
          border: Border.all(
            color: value ? AppColors.primaryPink : Colors.grey.shade200,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: value ? AppColors.primaryPink : Colors.grey.shade400,
              size: isMobile ? 24 : 32,
            ),
            SizedBox(height: isMobile ? 6 : 8),
            Text(
              label,
              style: TextStyle(
                fontSize: isMobile ? 12 : 14,
                fontWeight: FontWeight.bold,
                color: value ? AppColors.primaryPink : Colors.grey.shade500,
              ),
            ),
            SizedBox(height: isMobile ? 2 : 4),
            if (value)
              Icon(
                Icons.check_circle,
                color: AppColors.primaryPink,
                size: isMobile ? 14 : 16,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkRecordsListSection(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(right: 8.0, bottom: isMobile ? 12.0 : 16.0),
          child: Text(
            'سجل العمل السابق',
            style: TextStyle(
              fontSize: isMobile ? 15 : 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        StreamBuilder<List<WorkRecord>>(
          stream: _firebaseService.getWorkRecordsForDriver(widget.driver.id!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(child: Text('حدث خطأ: ${snapshot.error}'));
            }

            final records = snapshot.data ?? [];

            if (records.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    children: [
                      Icon(
                        Icons.history,
                        size: 48,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد سجلات مسجلة',
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: records.length,
              itemBuilder: (context, index) {
                final record = records[index];
                return Dismissible(
                  key: Key(record.id ?? index.toString()),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerLeft,
                    padding: EdgeInsets.only(left: isMobile ? 16 : 20),
                    decoration: BoxDecoration(
                      color: Colors.red.shade100,
                      borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                    ),
                    child: const Icon(Icons.delete, color: Colors.red),
                  ),
                  confirmDismiss: (direction) async {
                    _deleteWorkRecord(record);
                    return false; // Handled in function
                  },
                  child: Container(
                    margin: EdgeInsets.only(bottom: isMobile ? 8 : 12),
                    padding: EdgeInsets.all(isMobile ? 12 : 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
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
                          padding: EdgeInsets.all(isMobile ? 8 : 12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(
                              isMobile ? 8 : 12,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                DateFormat('dd').format(record.date),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: isMobile ? 14 : 18,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                DateFormat('MMM').format(record.date),
                                style: TextStyle(
                                  fontSize: isMobile ? 10 : 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: isMobile ? 12 : 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (record.overtimeHours > 0)
                                Padding(
                                  padding: EdgeInsets.only(
                                    bottom: isMobile ? 3 : 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.access_time,
                                        size: isMobile ? 14 : 16,
                                        color: AppColors.primaryPink,
                                      ),
                                      SizedBox(width: isMobile ? 6 : 8),
                                      Flexible(
                                        child: Text(
                                          '${record.overtimeHours} ساعات إضافية',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: isMobile ? 12 : 14,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Wrap(
                                spacing: 12,
                                children: [
                                  if (record.hasBreakfast)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.free_breakfast,
                                          size: isMobile ? 14 : 16,
                                          color: Colors.grey.shade600,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'فطور',
                                          style: TextStyle(
                                            fontSize: isMobile ? 11 : 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (record.hasLunch)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.lunch_dining,
                                          size: isMobile ? 14 : 16,
                                          color: Colors.grey.shade600,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'غذاء',
                                          style: TextStyle(
                                            fontSize: isMobile ? 11 : 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (!record.hasBreakfast &&
                                      !record.hasLunch &&
                                      record.overtimeHours == 0)
                                    Text(
                                      'لا توجد تفاصيل',
                                      style: TextStyle(
                                        color: Colors.grey.shade400,
                                        fontSize: isMobile ? 11 : 13,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.edit_outlined,
                            color: AppColors.primaryPink,
                            size: isMobile ? 20 : 24,
                          ),
                          onPressed: () => _editWorkRecord(record),
                          padding: EdgeInsets.all(isMobile ? 4 : 8),
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: Colors.grey,
                            size: isMobile ? 20 : 24,
                          ),
                          onPressed: () => _deleteWorkRecord(record),
                          padding: EdgeInsets.all(isMobile ? 4 : 8),
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
