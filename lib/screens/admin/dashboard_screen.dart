import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/event_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/routes/app_router.dart';
import '../shared/loading_widgets.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final eventService = context.read<EventService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authService.signOut();
              if (context.mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRouter.login,
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.paddingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Section
            Text(
              'Welcome, Admin!',
              style: AppTextStyles.heading1,
            ),
            const SizedBox(height: AppDimensions.paddingS),
            Text(
              'Manage your campus events and users',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.paddingXL),

            // Statistics Cards
            FutureBuilder<Map<String, int>>(
              future: eventService.getEventStatistics(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const CustomLoadingIndicator(
                    message: 'Loading statistics...',
                  );
                }

                final stats = snapshot.data!;
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            title: 'Total Events',
                            value: stats['total'].toString(),
                            icon: Icons.event,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.paddingM),
                        Expanded(
                          child: _StatCard(
                            title: 'Pending',
                            value: stats['pending'].toString(),
                            icon: Icons.pending,
                            color: AppColors.warning,
                            onTap: () {
                              Navigator.of(context).pushNamed(
                                AppRouter.adminEvents,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.paddingM),
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            title: 'Approved',
                            value: stats['approved'].toString(),
                            icon: Icons.check_circle,
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.paddingM),
                        Expanded(
                          child: _StatCard(
                            title: 'Completed',
                            value: stats['completed'].toString(),
                            icon: Icons.done_all,
                            color: AppColors.info,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppDimensions.paddingXL),

            // Quick Actions
            Text(
              'Quick Actions',
              style: AppTextStyles.heading2,
            ),
            const SizedBox(height: AppDimensions.paddingM),

            _ActionCard(
              title: 'Event Management',
              subtitle: 'Approve or reject event requests',
              icon: Icons.event_note,
              color: AppColors.primary,
              onTap: () {
                Navigator.of(context).pushNamed(AppRouter.adminEvents);
              },
            ),
            const SizedBox(height: AppDimensions.paddingM),

            _ActionCard(
              title: 'User Management',
              subtitle: 'Manage users and assign roles',
              icon: Icons.people,
              color: AppColors.secondary,
              onTap: () {
                Navigator.of(context).pushNamed(AppRouter.adminUsers);
              },
            ),
            const SizedBox(height: AppDimensions.paddingM),

            _ActionCard(
              title: 'Category Management',
              subtitle: 'Add or edit event categories',
              icon: Icons.category,
              color: AppColors.accent,
              onTap: () {
                Navigator.of(context).pushNamed(AppRouter.adminCategories);
              },
            ),
            const SizedBox(height: AppDimensions.paddingM),

            _ActionCard(
              title: 'Reports & Analytics',
              subtitle: 'View attendance and engagement reports',
              icon: Icons.analytics,
              color: AppColors.info,
              onTap: () {
                Navigator.of(context).pushNamed(AppRouter.adminReports);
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
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.paddingL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                color: color,
                size: AppDimensions.iconL,
              ),
              const SizedBox(height: AppDimensions.paddingM),
              Text(
                value,
                style: AppTextStyles.heading1.copyWith(
                  color: color,
                ),
              ),
              const SizedBox(height: AppDimensions.paddingS),
              Text(
                title,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.paddingL),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppDimensions.paddingM),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: AppDimensions.iconL,
                ),
              ),
              const SizedBox(width: AppDimensions.paddingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.heading3,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: AppDimensions.iconS,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
