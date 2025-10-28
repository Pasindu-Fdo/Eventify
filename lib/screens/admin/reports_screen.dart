import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../services/event_service.dart';
import '../../services/auth_service.dart';
import '../../services/category_service.dart';
import '../../core/constants/app_constants.dart';
import '../shared/loading_widgets.dart';

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final eventService = Provider.of<EventService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final categoryService = Provider.of<CategoryService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.paddingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event Statistics
            Text(
              'Event Statistics',
              style: AppTextStyles.heading2,
            ),
            const SizedBox(height: AppDimensions.paddingM),
            FutureBuilder<Map<String, int>>(
              future: eventService.getEventStatistics(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const CustomLoadingIndicator();
                }

                if (snapshot.hasError) {
                  return const Text('Error loading event statistics');
                }

                final stats = snapshot.data ?? {};

                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: AppDimensions.paddingM,
                  mainAxisSpacing: AppDimensions.paddingM,
                  childAspectRatio: 1.3,
                  children: [
                    _StatCard(
                      title: 'Total Events',
                      value: stats['total']?.toString() ?? '0',
                      icon: Icons.event,
                      color: AppColors.primary,
                    ),
                    _StatCard(
                      title: 'Pending',
                      value: stats['pending']?.toString() ?? '0',
                      icon: Icons.pending,
                      color: AppColors.warning,
                    ),
                    _StatCard(
                      title: 'Approved',
                      value: stats['approved']?.toString() ?? '0',
                      icon: Icons.check_circle,
                      color: AppColors.success,
                    ),
                    _StatCard(
                      title: 'Completed',
                      value: stats['completed']?.toString() ?? '0',
                      icon: Icons.done_all,
                      color: AppColors.accent,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppDimensions.paddingL),

            // User Statistics
            Text(
              'User Statistics',
              style: AppTextStyles.heading2,
            ),
            const SizedBox(height: AppDimensions.paddingM),
            StreamBuilder<List>(
              stream: authService.streamAllUsers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const CustomLoadingIndicator();
                }

                final users = snapshot.data ?? [];
                final admins = users.where((u) => u.role == UserRole.admin).length;
                final organizers = users.where((u) => u.role == UserRole.organizer).length;
                final regularUsers = users.where((u) => u.role == UserRole.user).length;

                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: AppDimensions.paddingM,
                  mainAxisSpacing: AppDimensions.paddingM,
                  childAspectRatio: 1.3,
                  children: [
                    _StatCard(
                      title: 'Total Users',
                      value: users.length.toString(),
                      icon: Icons.people,
                      color: AppColors.primary,
                    ),
                    _StatCard(
                      title: 'Admins',
                      value: admins.toString(),
                      icon: Icons.admin_panel_settings,
                      color: AppColors.error,
                    ),
                    _StatCard(
                      title: 'Organizers',
                      value: organizers.toString(),
                      icon: Icons.event_available,
                      color: AppColors.accent,
                    ),
                    _StatCard(
                      title: 'Regular Users',
                      value: regularUsers.toString(),
                      icon: Icons.person,
                      color: AppColors.info,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppDimensions.paddingL),

            // Category Statistics
            Text(
              'Category Statistics',
              style: AppTextStyles.heading2,
            ),
            const SizedBox(height: AppDimensions.paddingM),
            StreamBuilder(
              stream: categoryService.streamAllCategories(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const CustomLoadingIndicator();
                }

                final categories = snapshot.data ?? [];

                if (categories.isEmpty) {
                  return const Text('No categories available');
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: categories.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppDimensions.paddingS),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final color = Color(int.parse(category.colorHex.replaceFirst('#', '0xFF')));

                    return Card(
                      child: ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                          ),
                          child: Center(
                            child: const Text('📅', style: TextStyle(fontSize: 20)),
                          ),
                        ),
                        title: Text(category.name),
                        trailing: Text(
                          '${category.eventCount} events',
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingS),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: AppDimensions.paddingS),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: AppTextStyles.heading1.copyWith(color: color),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
