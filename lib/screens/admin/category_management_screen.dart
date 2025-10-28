import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/category_model.dart';
import '../../services/category_service.dart';
import '../../core/constants/app_constants.dart';
import '../shared/loading_widgets.dart';

class AdminCategoryManagementScreen extends StatelessWidget {
  const AdminCategoryManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final categoryService = Provider.of<CategoryService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Category Management'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCategoryDialog(context, categoryService),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<CategoryModel>>(
        stream: categoryService.streamAllCategories(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const CustomLoadingIndicator();
          }

          if (snapshot.hasError) {
            return ErrorStateWidget(
              message: 'Error loading categories',
              onRetry: () => (context as Element).markNeedsBuild(),
            );
          }

          final categories = snapshot.data ?? [];

          if (categories.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.category_outlined,
              title: 'No categories yet',
              message: 'Add categories for event organization',
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              (context as Element).markNeedsBuild();
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(AppDimensions.paddingM),
              itemCount: categories.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppDimensions.paddingM),
              itemBuilder: (context, index) {
                return _CategoryCard(
                  category: categories[index],
                  onEdit: () => _showCategoryDialog(context, categoryService, categories[index]),
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _showCategoryDialog(BuildContext context, CategoryService categoryService,
      [CategoryModel? category]) {
    final nameController = TextEditingController(text: category?.name ?? '');
    final descController = TextEditingController(text: category?.description ?? '');
    Color selectedColor = category != null
        ? Color(int.parse(category.colorHex.replaceFirst('#', '0xFF')))
        : AppColors.primary;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(category == null ? 'Add Category' : 'Edit Category'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Category Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppDimensions.paddingM),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: AppDimensions.paddingM),
                Row(
                  children: [
                    const Text('Color: '),
                    const SizedBox(width: AppDimensions.paddingS),
                    GestureDetector(
                      onTap: () async {
                        // Simple color picker with predefined colors
                        final colors = [
                          AppColors.primary,
                          AppColors.secondary,
                          AppColors.accent,
                          AppColors.techColor,
                          AppColors.sportsColor,
                          AppColors.cultureColor,
                          AppColors.academicColor,
                          AppColors.socialColor,
                          AppColors.otherColor,
                        ];

                        final color = await showDialog<Color>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Select Color'),
                            content: Wrap(
                              spacing: AppDimensions.paddingS,
                              runSpacing: AppDimensions.paddingS,
                              children: colors.map((color) {
                                return GestureDetector(
                                  onTap: () => Navigator.pop(context, color),
                                  child: Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.black12, width: 2),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        );

                        if (color != null) {
                          setState(() {
                            selectedColor = color;
                          });
                        }
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: selectedColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black12, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter category name')),
                  );
                  return;
                }

                try {
                  final colorHex =
                      '#${selectedColor.value.toRadixString(16).substring(2).toUpperCase()}';

                  if (category == null) {
                    // Create new category
                    final newCategory = CategoryModel(
                      id: '',
                      name: nameController.text.trim(),
                      description: descController.text.trim(),
                      colorHex: colorHex,
                      isActive: true,
                      eventCount: 0,
                      createdAt: DateTime.now(),
                      updatedAt: DateTime.now(),
                    );
                    await categoryService.createCategory(newCategory);
                  } else {
                    // Update existing category
                    await categoryService.updateCategory(category.id, {
                      'name': nameController.text.trim(),
                      'description': descController.text.trim(),
                      'colorHex': colorHex,
                    });
                  }

                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(category == null
                            ? 'Category created successfully'
                            : 'Category updated successfully'),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: Text(category == null ? 'Create' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final CategoryModel category;
  final VoidCallback onEdit;

  const _CategoryCard({required this.category, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final categoryService = Provider.of<CategoryService>(context, listen: false);
    final color = Color(int.parse(category.colorHex.replaceFirst('#', '0xFF')));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Icon
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                  child: Center(
                    child: const Text(
                      '📅',
                      style: TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.paddingM),

                // Name and Description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        style: AppTextStyles.heading3,
                      ),
                      if (category.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          category.description,
                          style: AppTextStyles.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),

                // Active/Inactive Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.paddingS,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: category.isActive
                        ? AppColors.success.withOpacity(0.1)
                        : Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                  child: Text(
                    category.isActive ? 'ACTIVE' : 'INACTIVE',
                    style: AppTextStyles.caption.copyWith(
                      color: category.isActive ? AppColors.success : Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.paddingM),

            // Event Count
            Text(
              '${category.eventCount} events',
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: AppDimensions.paddingM),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit, size: AppDimensions.iconS),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: AppDimensions.paddingS),
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.paddingS),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      try {
                        await categoryService.toggleCategoryStatus(category.id, !category.isActive);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Category ${category.isActive ? 'deactivated' : 'activated'}',
                              ),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      }
                    },
                    icon: Icon(
                      category.isActive ? Icons.visibility_off : Icons.visibility,
                      size: AppDimensions.iconS,
                    ),
                    label: Text(category.isActive ? 'Deactivate' : 'Activate'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: category.isActive ? AppColors.warning : AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: AppDimensions.paddingS),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
