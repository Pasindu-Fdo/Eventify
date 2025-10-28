import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/committee_model.dart';
import '../../models/event_model.dart';
import '../../models/user_model.dart';
import '../../services/committee_service.dart';
import '../../services/event_service.dart';
import '../../services/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../shared/loading_widgets.dart';

class CommitteeDashboardScreen extends StatelessWidget {
  const CommitteeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final committeeService = Provider.of<CommitteeService>(context, listen: false);
    final currentUserAuth = authService.currentUser;

    if (currentUserAuth == null) {
      return const Scaffold(body: Center(child: Text('Please login')));
    }

    return FutureBuilder<UserModel?>(
      future: authService.getUserProfile(currentUserAuth.uid),
      builder: (context, userSnapshot) {
        final currentUser = userSnapshot.data;
        
        return Scaffold(
          appBar: AppBar(
            title: const Text('Committee Dashboard'),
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
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, ${currentUser?.name ?? "Committee Member"}',
                  style: AppTextStyles.heading2,
                ),
                const SizedBox(height: AppDimensions.paddingS),
                Text('Your assigned events', style: AppTextStyles.bodyMedium),
                const SizedBox(height: AppDimensions.paddingL),

                // Assigned Events
                StreamBuilder<List<CommitteeMember>>(
                  stream: committeeService.streamUserCommitteeAssignments(currentUserAuth.uid),
                  builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const CustomLoadingIndicator();
                }

                if (snapshot.hasError) {
                  return const Text('Error loading assignments');
                }

                final assignments = snapshot.data ?? [];

                if (assignments.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.assignment,
                    title: 'No assignments yet',
                    message: 'You haven\'t been assigned to any events',
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: assignments.length,
                  separatorBuilder: (context, index) => const SizedBox(height: AppDimensions.paddingM),
                  itemBuilder: (context, index) {
                    return _AssignmentCard(assignment: assignments[index]);
                  },
                );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  final CommitteeMember assignment;

  const _AssignmentCard({required this.assignment});

  Color _getRoleColor() {
    switch (assignment.role) {
      case CommitteeRole.coOrganizer:
        return AppColors.primary;
      case CommitteeRole.media:
        return AppColors.secondary;
      case CommitteeRole.finance:
        return AppColors.accent;
      case CommitteeRole.registration:
        return AppColors.info;
      case CommitteeRole.marketing:
        return AppColors.warning;
      case CommitteeRole.logistics:
        return Colors.purple;
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventService = Provider.of<EventService>(context, listen: false);

    return FutureBuilder<EventModel?>(
      future: eventService.getEventById(assignment.eventId),
      builder: (context, snapshot) {
        final event = snapshot.data;

        return Card(
          child: ListTile(
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: _getRoleColor().withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
              ),
              child: Icon(_getRoleIcon(), color: _getRoleColor()),
            ),
            title: Text(
              event?.title ?? 'Loading...',
              style: AppTextStyles.bodyLarge,
            ),
            subtitle: Text(
              assignment.role.name.toUpperCase(),
              style: AppTextStyles.caption.copyWith(
                color: _getRoleColor(),
                fontWeight: FontWeight.bold,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: event != null
                ? () {
                    Navigator.pushNamed(
                      context,
                      '/committee/event-details',
                      arguments: event.id,
                    );
                  }
                : null,
          ),
        );
      },
    );
  }

  IconData _getRoleIcon() {
    switch (assignment.role) {
      case CommitteeRole.coOrganizer:
        return Icons.manage_accounts;
      case CommitteeRole.media:
        return Icons.camera_alt;
      case CommitteeRole.finance:
        return Icons.attach_money;
      case CommitteeRole.registration:
        return Icons.how_to_reg;
      case CommitteeRole.marketing:
        return Icons.campaign;
      case CommitteeRole.logistics:
        return Icons.local_shipping;
    }
  }
}
