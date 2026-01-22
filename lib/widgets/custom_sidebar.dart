import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// عنصر في الشريط الجانبي
class SidebarItem {
  final IconData icon;
  final String title;
  final String? badge;
  final VoidCallback? onTap;
  final bool isExpandable;
  final List<SidebarItem>? children;

  const SidebarItem({
    required this.icon,
    required this.title,
    this.badge,
    this.onTap,
    this.isExpandable = false,
    this.children,
  });
}

/// الشريط الجانبي المخصص
class CustomSidebar extends StatefulWidget {
  final String logoText;
  final String? logoImagePath;
  final List<SidebarItem> items;
  final int selectedIndex;
  final Function(int)? onItemSelected;
  final Widget? footer;
  final bool isCollapsed;
  final VoidCallback? onToggleCollapse;

  const CustomSidebar({
    super.key,
    this.logoText = 'Lector.',
    this.logoImagePath,
    required this.items,
    this.selectedIndex = 0,
    this.onItemSelected,
    this.footer,
    this.isCollapsed = false,
    this.onToggleCollapse,
  });

  @override
  State<CustomSidebar> createState() => _CustomSidebarState();
}

class _CustomSidebarState extends State<CustomSidebar> {
  final Set<int> _expandedItems = {};

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.isCollapsed ? 70 : 260,
      decoration: const BoxDecoration(
        gradient: AppGradients.sidebarGradient,
      ),
      child: Column(
        children: [
          // Logo Section
          _buildLogoSection(),

          // Menu Items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              itemCount: widget.items.length,
              itemBuilder: (context, index) {
                return _buildMenuItem(widget.items[index], index);
              },
            ),
          ),

          // Footer
          if (widget.footer != null) widget.footer!,
        ],
      ),
    );
  }

  Widget _buildLogoSection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          // Logo Icon
          Container(
            width: 40,
            height: 40,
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
          if (!widget.isCollapsed) ...[
            const SizedBox(width: AppSpacing.md),
            Text(
              widget.logoText,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuItem(SidebarItem item, int index) {
    final isSelected = widget.selectedIndex == index;
    final isExpanded = _expandedItems.contains(index);

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.medium),
            gradient: isSelected ? AppGradients.pinkGradient : null,
            color: isSelected ? null : Colors.transparent,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.medium),
              onTap: () {
                if (item.isExpandable) {
                  setState(() {
                    if (isExpanded) {
                      _expandedItems.remove(index);
                    } else {
                      _expandedItems.add(index);
                    }
                  });
                } else {
                  widget.onItemSelected?.call(index);
                  item.onTap?.call();
                }
              },
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.isCollapsed ? AppSpacing.sm : AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Icon(
                      item.icon,
                      color: isSelected ? Colors.white : Colors.white70,
                      size: 22,
                    ),
                    if (!widget.isCollapsed) ...[
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          item.title,
                          style: isSelected
                              ? AppTextStyles.sidebarItemActive
                              : AppTextStyles.sidebarItem,
                        ),
                      ),
                      if (item.badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryOrange,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            item.badge!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      if (item.isExpandable)
                        Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          color: Colors.white70,
                          size: 20,
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        // Children items
        if (item.isExpandable && isExpanded && item.children != null)
          ...item.children!.asMap().entries.map((entry) {
            return _buildSubMenuItem(entry.value, index, entry.key);
          }),
      ],
    );
  }

  Widget _buildSubMenuItem(SidebarItem item, int parentIndex, int childIndex) {
    return Container(
      margin: const EdgeInsets.only(
        right: AppSpacing.lg,
        left: AppSpacing.sm,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.small),
          onTap: item.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.white54,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  item.title,
                  style: AppTextStyles.sidebarItem.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
