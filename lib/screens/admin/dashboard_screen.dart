import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/auth_service.dart';
import '../../services/event_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/routes/app_router.dart';
import '../shared/loading_widgets.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final eventService = context.read<EventService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        elevation: 0,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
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
            // Welcome Section with gradient
            Container(
              padding: const EdgeInsets.all(AppDimensions.paddingL),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.primary.withOpacity(0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Welcome, Admin!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.paddingS),
                  Text(
                    'Manage your campus events and users',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 16,
                    ),
                  ),
                ],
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
                final total = stats['total'] ?? 0;
                final pending = stats['pending'] ?? 0;
                final approved = stats['approved'] ?? 0;
                final completed = stats['completed'] ?? 0;

                return Column(
                  children: [
                    // Statistics Row 1
                    Row(
                      children: [
                        Expanded(
                          child: _EnhancedStatCard(
                            title: 'Total Events',
                            value: total.toString(),
                            icon: Icons.event,
                            color: AppColors.primary,
                            percentage: '+12%',
                          ),
                        ),
                        const SizedBox(width: AppDimensions.paddingM),
                        Expanded(
                          child: _EnhancedStatCard(
                            title: 'Pending',
                            value: pending.toString(),
                            icon: Icons.pending,
                            color: AppColors.warning,
                            percentage: pending > 0 ? '$pending waiting' : 'All caught up',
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
                    // Statistics Row 2
                    Row(
                      children: [
                        Expanded(
                          child: _EnhancedStatCard(
                            title: 'Approved',
                            value: approved.toString(),
                            icon: Icons.check_circle,
                            color: AppColors.success,
                            percentage: '+8%',
                          ),
                        ),
                        const SizedBox(width: AppDimensions.paddingM),
                        Expanded(
                          child: _EnhancedStatCard(
                            title: 'Completed',
                            value: completed.toString(),
                            icon: Icons.done_all,
                            color: AppColors.info,
                            percentage: '+5%',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.paddingL),

                    // Event Status Chart
                    _EventStatusChart(
                      total: total,
                      pending: pending,
                      approved: approved,
                      completed: completed,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppDimensions.paddingXL),

            // Quick Actions
            Text(
              'Quick Actions',
              style: AppTextStyles.heading2.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDimensions.paddingM),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: AppDimensions.paddingM,
              mainAxisSpacing: AppDimensions.paddingM,
              childAspectRatio: 0.95,
              children: [
                _ModernActionCard(
                  title: 'Event\nManagement',
                  subtitle: 'Approve events',
                  icon: Icons.event_note,
                  color: AppColors.primary,
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRouter.adminEvents);
                  },
                ),
                _ModernActionCard(
                  title: 'User\nApproval',
                  subtitle: 'Review users',
                  icon: Icons.verified_user,
                  color: AppColors.success,
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRouter.adminUserApprovals);
                  },
                ),
                _ModernActionCard(
                  title: 'User\nManagement',
                  subtitle: 'Manage users',
                  icon: Icons.people,
                  color: AppColors.secondary,
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRouter.adminUsers);
                  },
                ),
                _ModernActionCard(
                  title: 'Categories',
                  subtitle: 'Manage events',
                  icon: Icons.category,
                  color: AppColors.accent,
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRouter.adminCategories);
                  },
                ),
                _ModernActionCard(
                  title: 'Reports',
                  subtitle: 'View analytics',
                  icon: Icons.analytics,
                  color: AppColors.info,
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRouter.adminReports);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EnhancedStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String percentage;
  final VoidCallback? onTap;

  const _EnhancedStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.percentage,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            gradient: LinearGradient(
              colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.all(AppDimensions.paddingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(AppDimensions.paddingS),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(height: AppDimensions.paddingS),
              Text(
                value,
                style: AppTextStyles.heading2.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.paddingXS),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  percentage,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventStatusChart extends StatelessWidget {
  final int total;
  final int pending;
  final int approved;
  final int completed;

  const _EventStatusChart({
    required this.total,
    required this.pending,
    required this.approved,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Event Status Distribution',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDimensions.paddingL),
            SizedBox(
              height: 300,
              child: PieChart(
                PieChartData(
                  sections: _createPieSections(),
                  centerSpaceRadius: 0,
                  sectionsSpace: 2,
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.paddingL),
            _buildLegend(),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _createPieSections() {
    return [
      PieChartSectionData(
        value: pending.toDouble(),
        color: AppColors.warning,
        title: pending.toString(),
        titleStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
      PieChartSectionData(
        value: approved.toDouble(),
        color: AppColors.success,
        title: approved.toString(),
        titleStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
      PieChartSectionData(
        value: completed.toDouble(),
        color: AppColors.primary,
        title: completed.toString(),
        titleStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    ];
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _LegendItem(
          color: AppColors.warning,
          label: 'Pending',
          value: pending,
        ),
        _LegendItem(
          color: AppColors.success,
          label: 'Approved',
          value: approved,
        ),
        _LegendItem(
          color: AppColors.primary,
          label: 'Completed',
          value: completed,
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final int value;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTextStyles.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value.toString(),
          style: AppTextStyles.heading3.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _ModernActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ModernActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            gradient: LinearGradient(
              colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.all(AppDimensions.paddingM),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(AppDimensions.paddingS),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 32,
                ),
              ),
              const SizedBox(height: AppDimensions.paddingS),
              Text(
                title,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
