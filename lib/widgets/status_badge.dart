import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// شارة الحالة
enum StatusType {
  success,
  warning,
  error,
  info,
  pending,
  active,
  inactive,
}

class StatusBadge extends StatelessWidget {
  final String text;
  final StatusType type;
  final bool showDot;

  const StatusBadge({
    super.key,
    required this.text,
    this.type = StatusType.info,
    this.showDot = true,
  });

  factory StatusBadge.success(String text) =>
      StatusBadge(text: text, type: StatusType.success);

  factory StatusBadge.warning(String text) =>
      StatusBadge(text: text, type: StatusType.warning);

  factory StatusBadge.error(String text) =>
      StatusBadge(text: text, type: StatusType.error);

  factory StatusBadge.info(String text) =>
      StatusBadge(text: text, type: StatusType.info);

  factory StatusBadge.pending(String text) =>
      StatusBadge(text: text, type: StatusType.pending);

  factory StatusBadge.active(String text) =>
      StatusBadge(text: text, type: StatusType.active);

  factory StatusBadge.inactive(String text) =>
      StatusBadge(text: text, type: StatusType.inactive);

  Color get _backgroundColor {
    switch (type) {
      case StatusType.success:
      case StatusType.active:
        return AppColors.success.withValues(alpha: 0.1);
      case StatusType.warning:
      case StatusType.pending:
        return AppColors.warning.withValues(alpha: 0.1);
      case StatusType.error:
      case StatusType.inactive:
        return AppColors.error.withValues(alpha: 0.1);
      case StatusType.info:
        return AppColors.info.withValues(alpha: 0.1);
    }
  }

  Color get _textColor {
    switch (type) {
      case StatusType.success:
      case StatusType.active:
        return AppColors.success;
      case StatusType.warning:
      case StatusType.pending:
        return const Color(0xFFE67E22);
      case StatusType.error:
      case StatusType.inactive:
        return AppColors.error;
      case StatusType.info:
        return const Color(0xFF3498DB);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.circular),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: _textColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: AppTextStyles.bodySmall.copyWith(
              color: _textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// شارة إشعار
class NotificationBadge extends StatelessWidget {
  final int count;
  final Widget child;
  final Color? backgroundColor;
  final Color? textColor;

  const NotificationBadge({
    super.key,
    required this.count,
    required this.child,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (count > 0)
          Positioned(
            right: -5,
            top: -5,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: backgroundColor ?? AppColors.error,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: TextStyle(
                  color: textColor ?? Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

/// شارة النسبة المئوية
class PercentageBadge extends StatelessWidget {
  final double percentage;
  final Color? color;
  final bool showIcon;

  const PercentageBadge({
    super.key,
    required this.percentage,
    this.color,
    this.showIcon = true,
  });

  bool get _isPositive => percentage >= 0;

  Color get _color =>
      color ?? (_isPositive ? AppColors.success : AppColors.error);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon)
            Icon(
              _isPositive ? Icons.trending_up : Icons.trending_down,
              color: _color,
              size: 14,
            ),
          if (showIcon) const SizedBox(width: 4),
          Text(
            '${_isPositive ? '+' : ''}${percentage.toStringAsFixed(1)}%',
            style: AppTextStyles.bodySmall.copyWith(
              color: _color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
