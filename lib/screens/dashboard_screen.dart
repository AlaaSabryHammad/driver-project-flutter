import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/user_model.dart';
import '../models/driver_model.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import '../core/theme/app_theme.dart';
import '../widgets/stat_card.dart';
import '../widgets/custom_card.dart';
import 'drivers_screen.dart';
import 'users_management_screen.dart';
import 'login_screen.dart';
import 'all_drivers_report_screen.dart';
import 'all_companies_report_screen.dart';
import 'products_screen.dart';
import 'companies_screen.dart';
import 'supplies_screen.dart';
import 'receipts_screen.dart';
import 'vehicles_screen.dart';
import 'organization_documents_screen.dart';
import 'driver_home_screen.dart';
import '../widgets/expiry_alerts_widget.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  UserModel? _currentUser;
  bool _isLoadingUser = true;
  int _selectedIndex = 0;
  String? _driversStatusFilter;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final user = _authService.currentUser;
      if (user != null) {
        final userData = await _authService.getUserData(user.uid);
        setState(() {
          _currentUser = userData;
          _isLoadingUser = false;
        });
      }
    } catch (e) {
      setState(() => _isLoadingUser = false);
    }
  }

  bool get isMobile {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (e) {
      return false;
    }
  }

  String _getRoleText(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 'مدير النظام';
      case UserRole.manager:
        return 'مدير';
      case UserRole.monitor:
        return 'مراقب';
      case UserRole.driver:
        return 'سائق';
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
            const Text('تسجيل الخروج', style: AppTextStyles.heading3),
          ],
        ),
        content: const Text(
          'هل أنت متأكد من تسجيل الخروج؟',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'إلغاء',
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
            child: const Text('تسجيل الخروج'),
          ),
        ],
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

  @override
  Widget build(BuildContext context) {
    if (_isLoadingUser) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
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
              const CircularProgressIndicator(color: AppColors.primaryPink),
            ],
          ),
        ),
      );
    }

    // If user is a driver, show driver home screen
    if (_currentUser?.role == UserRole.driver) {
      return const DriverHomeScreen();
    }

    if (isMobile) {
      return _buildMobileLayout();
    } else {
      return _buildDesktopLayout();
    }
  }

  Widget _buildMobileLayout() {
    return Scaffold(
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
            const Text('Drivers', style: AppTextStyles.heading3),
          ],
        ),
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_outlined),
            onPressed: _handleLogout,
            tooltip: 'تسجيل الخروج',
            color: AppColors.error,
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: _getSelectedScreen(),
    );
  }

  Widget _buildDesktopLayout() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(child: _getSelectedScreen()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Search Bar
          Expanded(
            child: Container(
              height: 45,
              constraints: const BoxConstraints(maxWidth: 400),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppRadius.medium),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'بحث...',
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textLight,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.textLight,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: AppSpacing.lg),

          // Notifications
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Stack(
              children: [
                const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.textSecondary,
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: AppSpacing.md),

          // User Info
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: AppGradients.primaryGradient,
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                  ),
                  child: Center(
                    child: Text(
                      _currentUser?.name[0].toUpperCase() ?? 'A',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentUser?.name ?? '',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _getRoleText(_currentUser?.role ?? UserRole.monitor),
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.logout_outlined, size: 20),
                  onPressed: _handleLogout,
                  color: AppColors.error,
                  tooltip: 'تسجيل الخروج',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _getSelectedScreen() {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboard();
      case 1:
        return DriversScreen(initialStatusFilter: _driversStatusFilter);
      case 2:
        return _currentUser?.isAdmin ?? false
            ? const UsersManagementScreen()
            : const Center(child: Text('غير مصرح لك بالوصول'));
      case 3:
        return const VehiclesScreen();
      case 4:
        return _currentUser?.role != UserRole.monitor
            ? const ProductsScreen()
            : const Center(child: Text('غير مصرح لك بالوصول'));
      case 5:
        return _currentUser?.role != UserRole.monitor
            ? const CompaniesScreen()
            : const Center(child: Text('غير مصرح لك بالوصول'));
      case 6:
        return const SuppliesScreen();
      case 7:
        return _currentUser?.role != UserRole.monitor
            ? const ReceiptsScreen()
            : const Center(child: Text('غير مصرح لك بالوصول'));
      case 8:
        return _currentUser?.role != UserRole.monitor
            ? const OrganizationDocumentsScreen()
            : const Center(child: Text('غير مصرح لك بالوصول'));
      default:
        return _buildDashboard();
    }
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: AppColors.sidebarDark,
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 24),
            decoration: BoxDecoration(
              color: AppColors.sidebarDark,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Logo Section
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryPink.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          decoration: BoxDecoration(
                            gradient: AppGradients.primaryGradient,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.local_shipping_rounded,
                            color: Colors.white,
                            size: 40,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // App Name
                const Text(
                  'نظام إدارة السائقين',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 20),
                // User Info Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: AppGradients.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryPink.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // User Avatar
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            _currentUser?.name[0].toUpperCase() ?? 'A',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryPink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // User Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentUser?.name ?? '',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _getRoleText(
                                  _currentUser?.role ?? UserRole.monitor,
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Settings Icon
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.settings_outlined,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Menu Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              children: [
                _buildDrawerItem(
                  icon: Icons.dashboard_rounded,
                  title: 'لوحة التحكم',
                  index: 0,
                ),
                _buildDrawerItem(
                  icon: Icons.people_alt_rounded,
                  title: 'السائقين',
                  index: 1,
                ),
                if (_currentUser?.isAdmin ?? false)
                  _buildDrawerItem(
                    icon: Icons.admin_panel_settings_rounded,
                    title: 'إدارة المستخدمين',
                    index: 2,
                  ),

                _buildSectionHeader('إدارة السيارات'),
                _buildDrawerItem(
                  icon: Icons.directions_car_rounded,
                  title: 'السيارات',
                  index: 3,
                ),

                _buildSectionHeader('الحسابات والتوريدات'),
                _buildDrawerItem(
                  icon: Icons.inventory_2_rounded,
                  title: 'المنتجات',
                  index: 4,
                ),
                _buildDrawerItem(
                  icon: Icons.business_rounded,
                  title: 'الشركات',
                  index: 5,
                ),
                _buildDrawerItem(
                  icon: Icons.local_shipping_rounded,
                  title: 'التوريدات',
                  index: 6,
                ),
                _buildDrawerItem(
                  icon: Icons.receipt_long_rounded,
                  title: 'سندات القبض',
                  index: 7,
                ),
                _buildDrawerItem(
                  icon: Icons.folder_special_rounded,
                  title: 'ملفات المؤسسة',
                  index: 8,
                ),
              ],
            ),
          ),

          // Logout
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  Navigator.pop(context);
                  _handleLogout();
                },
                borderRadius: BorderRadius.circular(AppRadius.medium),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        color: AppColors.error,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'تسجيل الخروج',
                        style: TextStyle(
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.white.withValues(alpha: 0.5),
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required int index,
  }) {
    final isSelected = _selectedIndex == index;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              _selectedIndex = index;
              if (index == 1) _driversStatusFilter = null;
            });
            Navigator.pop(context);
          },
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              gradient: isSelected ? AppGradients.pinkGradient : null,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: isSelected ? Colors.white : Colors.white70,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 260,
      decoration: const BoxDecoration(gradient: AppGradients.sidebarGradient),
      child: Column(
        children: [
          // Logo
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    gradient: AppGradients.pinkGradient,
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                  ),
                  child: const Icon(
                    Icons.local_shipping,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                const Text(
                  'Drivers',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // Menu Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              children: [
                _buildSidebarItem(
                  icon: Icons.dashboard_rounded,
                  title: 'لوحة التحكم',
                  index: 0,
                ),
                _buildSidebarItem(
                  icon: Icons.people_alt_rounded,
                  title: 'السائقين',
                  index: 1,
                ),
                if (_currentUser?.isAdmin ?? false)
                  _buildSidebarItem(
                    icon: Icons.admin_panel_settings_rounded,
                    title: 'إدارة المستخدمين',
                    index: 2,
                  ),

                _buildSidebarSectionHeader('إدارة السيارات'),
                _buildSidebarItem(
                  icon: Icons.directions_car_rounded,
                  title: 'السيارات',
                  index: 3,
                ),

                _buildSidebarSectionHeader('الحسابات والتوريدات'),
                if (_currentUser?.role != UserRole.monitor)
                  _buildSidebarItem(
                    icon: Icons.inventory_2_rounded,
                    title: 'المنتجات',
                    index: 4,
                  ),
                if (_currentUser?.role != UserRole.monitor)
                  _buildSidebarItem(
                    icon: Icons.business_rounded,
                    title: 'الشركات',
                    index: 5,
                  ),
                _buildSidebarItem(
                  icon: Icons.local_shipping_rounded,
                  title: 'التوريدات',
                  index: 6,
                ),
                if (_currentUser?.role != UserRole.monitor)
                  _buildSidebarItem(
                    icon: Icons.receipt_long_rounded,
                    title: 'سندات القبض',
                    index: 7,
                  ),
                if (_currentUser?.role != UserRole.monitor)
                  _buildSidebarItem(
                    icon: Icons.folder_special_rounded,
                    title: 'ملفات المؤسسة',
                    index: 8,
                  ),
              ],
            ),
          ),

          // Version
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              'نسخة 1.0.0',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.white.withValues(alpha: 0.5),
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String title,
    required int index,
  }) {
    final isSelected = _selectedIndex == index;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() {
            _selectedIndex = index;
            if (index == 1) _driversStatusFilter = null;
          }),
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            decoration: BoxDecoration(
              gradient: isSelected ? AppGradients.pinkGradient : null,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: isSelected ? Colors.white : Colors.white70,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Section
          _buildWelcomeSection(),
          const SizedBox(height: 24),

          // Expiry Alerts
          const ExpiryAlertsWidget(daysThreshold: 30),

          // Statistics Cards
          _buildStatisticsCards(),
          const SizedBox(height: 24),

          // Report Button
          _buildReportButton(),
          const SizedBox(height: 24),

          // Charts Section
          _buildChartsSection(),
        ],
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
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
                  'مرحباً بك',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _currentUser?.name ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppRadius.circular),
                  ),
                  child: Text(
                    'آخر تسجيل دخول: ${_currentUser?.lastLogin != null ? DateFormat('yyyy-MM-dd HH:mm').format(_currentUser!.lastLogin!) : "الآن"}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!isMobile)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(AppRadius.large),
              ),
              child: const Icon(
                Icons.waving_hand_rounded,
                size: 48,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  void _openDriversWithFilter(String? filter) {
    setState(() {
      _driversStatusFilter = filter;
      _selectedIndex = 1;
    });
  }

  Widget _buildStatisticsCards() {
    return StreamBuilder<Map<String, int>>(
      stream: _firebaseService.getStatistics(),
      builder: (context, snapshot) {
        final stats = snapshot.data ?? {'total': 0, 'active': 0, 'inactive': 0};

        if (isMobile) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: StatCard.pink(
                      title: 'إجمالي السائقين',
                      value: '${stats['total']}',
                      icon: Icons.people_alt_rounded,
                      onTap: () => _openDriversWithFilter(null),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard.green(
                      title: 'السائقين النشطين',
                      value: '${stats['active']}',
                      icon: Icons.check_circle_rounded,
                      onTap: () => _openDriversWithFilter('active'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              StatCard(
                title: 'السائقين غير النشطين',
                value: '${stats['inactive']}',
                icon: Icons.cancel_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                ),
                onTap: () => _openDriversWithFilter('inactive'),
              ),
            ],
          );
        } else {
          return Row(
            children: [
              Expanded(
                child: StatCard.pink(
                  title: 'إجمالي السائقين',
                  value: '${stats['total']}',
                  icon: Icons.people_alt_rounded,
                  onTap: () => _openDriversWithFilter(null),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: StatCard.green(
                  title: 'السائقين النشطين',
                  value: '${stats['active']}',
                  icon: Icons.check_circle_rounded,
                  onTap: () => _openDriversWithFilter('active'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: StatCard(
                  title: 'السائقين غير النشطين',
                  value: '${stats['inactive']}',
                  icon: Icons.cancel_rounded,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                  ),
                  onTap: () => _openDriversWithFilter('inactive'),
                ),
              ),
            ],
          );
        }
      },
    );
  }

  Widget _buildReportButton() {
    return Column(
      children: [
        // Drivers Report Button
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: AppGradients.purpleGradient,
            borderRadius: BorderRadius.circular(AppRadius.large),
            boxShadow: AppShadows.coloredShadow(const Color(0xFF6C5CE7)),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AllDriversReportScreen(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(AppRadius.large),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? AppSpacing.md : AppSpacing.lg,
                  vertical: isMobile ? AppSpacing.md : AppSpacing.lg,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.all(isMobile ? 8 : 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppRadius.small),
                      ),
                      child: Icon(
                        Icons.print_rounded,
                        color: Colors.white,
                        size: isMobile ? 20 : 24,
                      ),
                    ),
                    SizedBox(width: isMobile ? 10 : 16),
                    Flexible(
                      child: Text(
                        isMobile
                            ? 'تقرير السائقين النشطين'
                            : 'تقرير شامل لجميع السائقين النشطين',
                        style: TextStyle(
                          fontSize: isMobile ? 14 : 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Companies Report Button
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: AppGradients.orangeGradient,
            borderRadius: BorderRadius.circular(AppRadius.large),
            boxShadow: AppShadows.coloredShadow(const Color(0xFFFF9800)),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AllCompaniesReportScreen(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(AppRadius.large),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? AppSpacing.md : AppSpacing.lg,
                  vertical: isMobile ? AppSpacing.md : AppSpacing.lg,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.all(isMobile ? 8 : 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppRadius.small),
                      ),
                      child: Icon(
                        Icons.business_rounded,
                        color: Colors.white,
                        size: isMobile ? 20 : 24,
                      ),
                    ),
                    SizedBox(width: isMobile ? 10 : 16),
                    Flexible(
                      child: Text(
                        isMobile ? 'تقرير الشركات' : 'تقرير شامل لجميع الشركات',
                        style: TextStyle(
                          fontSize: isMobile ? 14 : 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChartsSection() {
    return CustomCard(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: AppGradients.pinkGradient,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: const Icon(
                  Icons.analytics_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text('نظرة عامة', style: AppTextStyles.heading3),
            ],
          ),
          SizedBox(height: isMobile ? 20 : 24),
          StreamBuilder<Map<String, int>>(
            stream: _firebaseService.getStatistics(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40.0),
                    child: CircularProgressIndicator(
                      color: AppColors.primaryPink,
                    ),
                  ),
                );
              }

              final stats =
                  snapshot.data ?? {'total': 0, 'active': 0, 'inactive': 0};

              if (isMobile) {
                return Column(
                  children: [
                    _buildDriverStatusPieChart(stats),
                    const SizedBox(height: 24),
                    _buildWorkRecordsChart(),
                  ],
                );
              } else {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 1, child: _buildDriverStatusPieChart(stats)),
                    const SizedBox(width: 24),
                    Expanded(flex: 2, child: _buildWorkRecordsChart()),
                  ],
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDriverStatusPieChart(Map<String, int> stats) {
    final int active = stats['active'] ?? 0;
    final int inactive = stats['inactive'] ?? 0;
    final int total = stats['total'] ?? 0;

    if (total == 0) {
      return Container(
        height: isMobile ? 200 : 300,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.pie_chart_outline,
              size: 48,
              color: AppColors.textLight.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              'لا توجد بيانات لعرضها',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textLight,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'حالة السائقين',
          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        ),
        SizedBox(height: isMobile ? 16 : 20),
        SizedBox(
          height: isMobile ? 180 : 250,
          child: PieChart(
            PieChartData(
              sectionsSpace: 3,
              centerSpaceRadius: isMobile ? 40 : 60,
              sections: [
                PieChartSectionData(
                  value: active.toDouble(),
                  title: '$active',
                  color: AppColors.success,
                  radius: isMobile ? 50 : 70,
                  titleStyle: TextStyle(
                    fontSize: isMobile ? 14 : 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                PieChartSectionData(
                  value: inactive.toDouble(),
                  title: '$inactive',
                  color: AppColors.error,
                  radius: isMobile ? 50 : 70,
                  titleStyle: TextStyle(
                    fontSize: isMobile ? 14 : 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: isMobile ? 12 : 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLegendItem('نشط', AppColors.success),
            SizedBox(width: isMobile ? 16 : 24),
            _buildLegendItem('غير نشط', AppColors.error),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isMobile ? 12 : 14,
          height: isMobile ? 12 : 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        SizedBox(width: isMobile ? 6 : 8),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildWorkRecordsChart() {
    return StreamBuilder<List<Driver>>(
      stream: _firebaseService.getDriversStream(),
      builder: (context, driversSnapshot) {
        if (driversSnapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: isMobile ? 200 : 300,
            alignment: Alignment.center,
            child: const CircularProgressIndicator(
              color: AppColors.primaryPink,
            ),
          );
        }

        final drivers = driversSnapshot.data ?? [];

        return FutureBuilder<Map<DateTime, int>>(
          future: _getWorkRecordsData(drivers),
          builder: (context, recordsSnapshot) {
            if (recordsSnapshot.connectionState == ConnectionState.waiting) {
              return Container(
                height: isMobile ? 200 : 300,
                alignment: Alignment.center,
                child: const CircularProgressIndicator(
                  color: AppColors.primaryPink,
                ),
              );
            }

            final recordsData = recordsSnapshot.data ?? {};

            if (recordsData.isEmpty) {
              return Container(
                height: isMobile ? 200 : 300,
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      size: 48,
                      color: AppColors.textLight.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'لا توجد سجلات عمل',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textLight,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'سجلات العمل (آخر 7 أيام)',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: isMobile ? 16 : 20),
                SizedBox(
                  height: isMobile ? 180 : 250,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: _getMaxYValue(recordsData),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final date = recordsData.keys.elementAt(groupIndex);
                            return BarTooltipItem(
                              '${DateFormat('d/M').format(date)}\n${rod.toY.toInt()} سجل',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() >= recordsData.length) {
                                return const Text('');
                              }
                              final date = recordsData.keys.elementAt(
                                value.toInt(),
                              );
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  DateFormat('d/M').format(date),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    fontSize: isMobile ? 10 : 11,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                value.toInt().toString(),
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontSize: isMobile ? 10 : 11,
                                ),
                              );
                            },
                            reservedSize: isMobile ? 28 : 32,
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 1,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: AppColors.borderLight,
                            strokeWidth: 1,
                          );
                        },
                      ),
                      barGroups: recordsData.entries.map((entry) {
                        final index = recordsData.keys.toList().indexOf(
                          entry.key,
                        );
                        return BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY: entry.value.toDouble(),
                              gradient: AppGradients.pinkGradient,
                              width: isMobile ? 14 : 22,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<Map<DateTime, int>> _getWorkRecordsData(List<Driver> drivers) async {
    final Map<DateTime, int> recordsPerDay = {};
    final now = DateTime.now();

    for (int i = 6; i >= 0; i--) {
      final date = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: i));
      recordsPerDay[date] = 0;
    }

    for (var driver in drivers) {
      if (driver.id == null) continue;

      try {
        final records = await _firebaseService
            .getWorkRecordsForDriver(driver.id!)
            .first;

        for (var record in records) {
          final recordDate = DateTime(
            record.date.year,
            record.date.month,
            record.date.day,
          );

          if (recordsPerDay.containsKey(recordDate)) {
            recordsPerDay[recordDate] = (recordsPerDay[recordDate] ?? 0) + 1;
          }
        }
      } catch (e) {
        // Skip errors
      }
    }

    return recordsPerDay;
  }

  double _getMaxYValue(Map<DateTime, int> data) {
    if (data.isEmpty) return 10;
    final maxValue = data.values.reduce((a, b) => a > b ? a : b);
    return (maxValue + 2).toDouble();
  }
}
