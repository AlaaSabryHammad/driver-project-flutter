import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// بطاقة مخصصة بتصميم عصري
class CustomCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Gradient? gradient;
  final double? width;
  final double? height;
  final VoidCallback? onTap;
  final double borderRadius;
  final List<BoxShadow>? boxShadow;
  final Border? border;

  const CustomCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.gradient,
    this.width,
    this.height,
    this.onTap,
    this.borderRadius = AppRadius.large,
    this.boxShadow,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: gradient == null ? (backgroundColor ?? AppColors.cardBackground) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow ?? AppShadows.cardShadow,
        border: border,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          child: Padding(
            padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// بطاقة مع عنوان
class TitledCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? action;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? contentPadding;

  const TitledCard({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.padding,
    this.contentPadding,
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTextStyles.heading3,
              ),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: contentPadding ?? EdgeInsets.zero,
            child: child,
          ),
        ],
      ),
    );
  }
}

/// بطاقة جدول البيانات
class DataTableCard extends StatelessWidget {
  final String title;
  final List<DataColumn> columns;
  final List<DataRow> rows;
  final Widget? headerAction;
  final bool showPagination;
  final int totalItems;
  final int currentPage;
  final int itemsPerPage;
  final ValueChanged<int>? onPageChanged;

  const DataTableCard({
    super.key,
    required this.title,
    required this.columns,
    required this.rows,
    this.headerAction,
    this.showPagination = false,
    this.totalItems = 0,
    this.currentPage = 1,
    this.itemsPerPage = 10,
    this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final totalPages = (totalItems / itemsPerPage).ceil();

    return CustomCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: AppTextStyles.heading3),
              if (headerAction != null) headerAction!,
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Table
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(
                AppColors.background,
              ),
              headingTextStyle: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
              dataTextStyle: AppTextStyles.bodyMedium,
              columns: columns,
              rows: rows,
              columnSpacing: 30,
              horizontalMargin: 16,
            ),
          ),

          // Pagination
          if (showPagination && totalPages > 1) ...[
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'عرض ${((currentPage - 1) * itemsPerPage) + 1} - ${(currentPage * itemsPerPage).clamp(0, totalItems)} من $totalItems',
                  style: AppTextStyles.bodySmall,
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: currentPage > 1
                          ? () => onPageChanged?.call(currentPage - 1)
                          : null,
                      color: AppColors.primaryPink,
                    ),
                    ...List.generate(
                      totalPages > 5 ? 5 : totalPages,
                      (index) {
                        final page = index + 1;
                        final isSelected = page == currentPage;
                        return GestureDetector(
                          onTap: () => onPageChanged?.call(page),
                          child: Container(
                            width: 32,
                            height: 32,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? AppGradients.primaryGradient
                                  : null,
                              color: isSelected ? null : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                '$page',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: currentPage < totalPages
                          ? () => onPageChanged?.call(currentPage + 1)
                          : null,
                      color: AppColors.primaryPink,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// بطاقة نشاط حديث
class ActivityCard extends StatelessWidget {
  final String title;
  final List<ActivityItem> activities;
  final VoidCallback? onViewAll;

  const ActivityCard({
    super.key,
    required this.title,
    required this.activities,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return TitledCard(
      title: title,
      action: onViewAll != null
          ? TextButton(
              onPressed: onViewAll,
              child: Text(
                'عرض الكل',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primaryPink,
                ),
              ),
            )
          : null,
      child: Column(
        children: activities.map((activity) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: activity.gradient ?? AppGradients.pinkGradient,
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                  ),
                  child: Icon(
                    activity.icon,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.title,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        activity.subtitle,
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  activity.time,
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// عنصر نشاط
class ActivityItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final String time;
  final Gradient? gradient;

  const ActivityItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.time,
    this.gradient,
  });
}
