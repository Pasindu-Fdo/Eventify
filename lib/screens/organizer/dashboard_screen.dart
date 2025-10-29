import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../models/user_model.dart';
import '../../services/event_service.dart';
import '../../services/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/datetime_helper.dart';
import '../shared/loading_widgets.dart';

class OrganizerDashboardScreen extends StatelessWidget {
  const OrganizerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final eventService = Provider.of<EventService>(context, listen: false);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please login')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Organizer Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authService.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          (context as Element).markNeedsBuild();
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.paddingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome
              FutureBuilder<UserModel?>(
                future: Provider.of<AuthService>(context, listen: false)
                    .getUserProfile(currentUser.uid),
                builder: (context, snapshot) {
                  final userName = snapshot.data?.name ?? currentUser.email ?? 'Organizer';
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome, $userName',
                        style: AppTextStyles.heading2,
                      ),
                      const SizedBox(height: AppDimensions.paddingS),
                      Text(
                        'Manage your events',
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppDimensions.paddingL),

              // Statistics
              StreamBuilder<List<EventModel>>(
                stream: eventService.streamEventsByOrganizer(currentUser.uid),
                builder: (context, snapshot) {
                  final events = snapshot.data ?? [];
                  final pending = events.where((e) => e.status == EventStatus.pending).length;
                  final approved = events.where((e) => e.status == EventStatus.approved).length;
                  final completed = events.where((e) => e.status == EventStatus.completed).length;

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
                        value: events.length.toString(),
                        icon: Icons.event,
                        color: AppColors.primary,
                      ),
                      _StatCard(
                        title: 'Pending',
                        value: pending.toString(),
                        icon: Icons.pending,
                        color: AppColors.warning,
                      ),
                      _StatCard(
                        title: 'Approved',
                        value: approved.toString(),
                        icon: Icons.check_circle,
                        color: AppColors.success,
                      ),
                      _StatCard(
                        title: 'Completed',
                        value: completed.toString(),
                        icon: Icons.done_all,
                        color: AppColors.accent,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppDimensions.paddingL),

              // Quick Actions
              Text(
                'Quick Actions',
                style: AppTextStyles.heading3,
              ),
              const SizedBox(height: AppDimensions.paddingM),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: AppDimensions.paddingM,
                mainAxisSpacing: AppDimensions.paddingM,
                childAspectRatio: 1.2,
                children: [
                  _ActionCard(
                    title: 'Create Event',
                    icon: Icons.add_circle,
                    color: AppColors.primary,
                    onTap: () => Navigator.pushNamed(context, '/organizer/create-event'),
                  ),
                  _ActionCard(
                    title: 'My Events',
                    icon: Icons.event_note,
                    color: AppColors.accent,
                    onTap: () => Navigator.pushNamed(context, '/organizer/my-events'),
                  ),
                  _ActionCard(
                    title: 'Committee',
                    icon: Icons.group,
                    color: AppColors.info,
                    onTap: () => Navigator.pushNamed(context, '/organizer/committee'),
                  ),
                  _ActionCard(
                    title: 'Attendees',
                    icon: Icons.people,
                    color: AppColors.secondary,
                    onTap: () => Navigator.pushNamed(context, '/organizer/attendees'),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.paddingL),

              // Recent Events
              Text(
                'My Recent Events',
                style: AppTextStyles.heading3,
              ),
              const SizedBox(height: AppDimensions.paddingM),
              StreamBuilder<List<EventModel>>(
                stream: eventService.streamEventsByOrganizer(currentUser.uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const CustomLoadingIndicator();
                  }

                  if (snapshot.hasError) {
                    return const Text('Error loading events');
                  }

                  final events = snapshot.data ?? [];

                  if (events.isEmpty) {
                    return const EmptyStateWidget(
                      icon: Icons.event_busy,
                      title: 'No events yet',
                      message: 'Create your first event to get started',
                    );
                  }

                  // Show only first 3 events
                  final recentEvents = events.take(3).toList();

                  return Column(
                    children: recentEvents.map((event) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppDimensions.paddingM),
                        child: _EventListItem(event: event),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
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
        padding: const EdgeInsets.all(10.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 26, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTextStyles.heading1.copyWith(color: color),
            ),
            const SizedBox(height: 2),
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

class _ActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.paddingM),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: AppDimensions.iconL, color: color),
              const SizedBox(height: AppDimensions.paddingS),
              Text(
                title,
                style: AppTextStyles.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventListItem extends StatelessWidget {
  final EventModel event;

  const _EventListItem({required this.event});

  Color _getStatusColor() {
    switch (event.status) {
      case EventStatus.pending:
        return AppColors.warning;
      case EventStatus.approved:
        return AppColors.success;
      case EventStatus.rejected:
        return AppColors.error;
      case EventStatus.cancelled:
        return Colors.grey;
      case EventStatus.completed:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: _getStatusColor().withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppDimensions.radiusS),
          ),
          child: Icon(_getStatusIcon(), color: _getStatusColor()),
        ),
        title: Text(
          event.title,
          style: AppTextStyles.bodyLarge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${DateTimeHelper.formatDate(event.startDate)} • ${event.status.name}',
          style: AppTextStyles.bodySmall,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.pushNamed(
            context,
            '/organizer/event-details',
            arguments: event.id,
          );
        },
      ),
    );
  }

  IconData _getStatusIcon() {
    switch (event.status) {
      case EventStatus.pending:
        return Icons.pending;
      case EventStatus.approved:
        return Icons.check_circle;
      case EventStatus.rejected:
        return Icons.cancel;
      case EventStatus.cancelled:
        return Icons.event_busy;
      case EventStatus.completed:
        return Icons.done_all;
    }
  }
}
