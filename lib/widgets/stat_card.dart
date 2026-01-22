import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// بطاقة إحصائية بتصميم عصري مع تدرج لوني
class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Gradient gradient;
  final Widget? chart;
  final VoidCallback? onTap;
  final double? width;
  final double? height;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.gradient,
    this.chart,
    this.onTap,
    this.width,
    this.height,
  });

  /// بطاقة وردية
  factory StatCard.pink({
    required String title,
    required String value,
    String? subtitle,
    IconData icon = Icons.trending_up,
    Widget? chart,
    VoidCallback? onTap,
  }) {
    return StatCard(
      title: title,
      value: value,
      subtitle: subtitle,
      icon: icon,
      gradient: AppGradients.pinkGradient,
      chart: chart,
      onTap: onTap,
    );
  }

  /// بطاقة بنفسجية
  factory StatCard.purple({
    required String title,
    required String value,
    String? subtitle,
    IconData icon = Icons.show_chart,
    Widget? chart,
    VoidCallback? onTap,
  }) {
    return StatCard(
      title: title,
      value: value,
      subtitle: subtitle,
      icon: icon,
      gradient: AppGradients.purpleGradient,
      chart: chart,
      onTap: onTap,
    );
  }

  /// بطاقة برتقالية
  factory StatCard.orange({
    required String title,
    required String value,
    String? subtitle,
    IconData icon = Icons.bar_chart,
    Widget? chart,
    VoidCallback? onTap,
  }) {
    return StatCard(
      title: title,
      value: value,
      subtitle: subtitle,
      icon: icon,
      gradient: AppGradients.orangeGradient,
      chart: chart,
      onTap: onTap,
    );
  }

  /// بطاقة خضراء
  factory StatCard.green({
    required String title,
    required String value,
    String? subtitle,
    IconData icon = Icons.check_circle,
    Widget? chart,
    VoidCallback? onTap,
  }) {
    return StatCard(
      title: title,
      value: value,
      subtitle: subtitle,
      icon: icon,
      gradient: AppGradients.greenGradient,
      chart: chart,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(AppRadius.large),
        boxShadow: AppShadows.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.large),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with icon
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Title
                    Expanded(
                      child: Text(
                        title,
                        style: AppTextStyles.statLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Icon
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppRadius.small),
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.md),

                // Value
                Text(
                  value,
                  style: AppTextStyles.statNumber,
                ),

                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle!,
                    style: AppTextStyles.statLabel.copyWith(
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                  ),
                ],

                // Chart (if provided)
                if (chart != null) ...[
                  const Spacer(),
                  chart!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// بطاقة إحصائية بسيطة (خلفية بيضاء)
class SimpleStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color iconColor;
  final Color? iconBackgroundColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const SimpleStatCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    this.iconColor = AppColors.primaryPink,
    this.iconBackgroundColor,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.large),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.large),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                // Icon
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: iconBackgroundColor ?? iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: 24,
                  ),
                ),

                const SizedBox(width: AppSpacing.md),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: AppTextStyles.heading3,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Trailing
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
