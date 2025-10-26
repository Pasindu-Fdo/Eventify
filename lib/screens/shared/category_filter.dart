import 'package:flutter/material.dart';
import '../../models/category_model.dart';
import '../../core/constants/app_constants.dart';

class CategoryFilterChips extends StatelessWidget {
  final List<CategoryModel> categories;
  final String? selectedCategoryId;
  final Function(String?) onCategorySelected;

  const CategoryFilterChips({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onCategorySelected,
  });

  Color _getCategoryColor(String colorHex) {
    try {
      return Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
    } catch (e) {
      return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingM),
        children: [
          // All Categories Chip
          Padding(
            padding: const EdgeInsets.only(right: AppDimensions.paddingS),
            child: FilterChip(
              label: const Text('All'),
              selected: selectedCategoryId == null,
              onSelected: (_) => onCategorySelected(null),
              backgroundColor: Colors.white,
              selectedColor: AppColors.primary.withOpacity(0.2),
              checkmarkColor: AppColors.primary,
              labelStyle: TextStyle(
                color: selectedCategoryId == null
                    ? AppColors.primary
                    : AppColors.textSecondary,
                fontWeight: selectedCategoryId == null
                    ? FontWeight.w600
                    : FontWeight.normal,
              ),
            ),
          ),

          // Category Chips
          ...categories.map((category) {
            final isSelected = selectedCategoryId == category.id;
            final categoryColor = _getCategoryColor(category.colorHex);

            return Padding(
              padding: const EdgeInsets.only(right: AppDimensions.paddingS),
              child: FilterChip(
                label: Text(category.name),
                selected: isSelected,
                onSelected: (_) => onCategorySelected(category.id),
                backgroundColor: Colors.white,
                selectedColor: categoryColor.withOpacity(0.2),
                checkmarkColor: categoryColor,
                labelStyle: TextStyle(
                  color: isSelected ? categoryColor : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
                avatar: category.iconUrl != null
                    ? null
                    : Icon(
                        Icons.category,
                        size: 18,
                        color: isSelected ? categoryColor : AppColors.textSecondary,
                      ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
