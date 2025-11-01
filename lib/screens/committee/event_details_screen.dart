import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../models/committee_model.dart';
import '../../services/event_service.dart';
import '../../services/committee_service.dart';
import '../../services/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/datetime_helper.dart';
import '../shared/loading_widgets.dart';

class CommitteeEventDetailsScreen extends StatelessWidget {
  final String eventId;

  const CommitteeEventDetailsScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context) {
    final eventService = Provider.of<EventService>(context, listen: false);
    final committeeService = Provider.of<CommitteeService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return const Scaffold(body: Center(child: Text('Please login')));
    }

    return StreamBuilder<EventModel?>(
      stream: eventService.streamEventById(eventId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: CustomLoadingIndicator());
        }

        final event = snapshot.data;
        if (event == null) {
          return const Scaffold(body: Center(child: Text('Event not found')));
        }

        // Get committee member details
        return FutureBuilder<CommitteeMember?>(
          future: committeeService.getCommitteeMember(currentUser.uid, eventId),
          builder: (context, committeeSnapshot) {
            final committeeMember = committeeSnapshot.data;
            
            return Scaffold(
              body: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    expandedHeight: 200,
                    pinned: true,
                    flexibleSpace: FlexibleSpaceBar(
                      title: Text(event.title),
                      background: event.bannerUrl != null
                          ? Image.network(event.bannerUrl!, fit: BoxFit.cover)
                          : Container(color: AppColors.primary),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(AppDimensions.paddingM),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Committee Role Badge
                          if (committeeMember != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.paddingM,
                                vertical: AppDimensions.paddingS,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.badge, color: AppColors.primary),
                                  const SizedBox(width: AppDimensions.paddingS),
                                  Text(
                                    _getRoleName(committeeMember.role),
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppDimensions.paddingL),
                          ],

                          // Description
                          Text('Description', style: AppTextStyles.heading3),
                          const SizedBox(height: AppDimensions.paddingS),
                          Text(event.description, style: AppTextStyles.bodyMedium),
                          const SizedBox(height: AppDimensions.paddingL),

                          // Event Details
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(AppDimensions.paddingM),
                              child: Column(
                                children: [
                                  _DetailRow(
                                    icon: Icons.calendar_today,
                                    label: 'Start',
                                    value: '${DateTimeHelper.formatDate(event.startDate)} ${DateTimeHelper.formatTime(event.startDate)}',
                                  ),
                                  const Divider(),
                                  _DetailRow(
                                    icon: Icons.event,
                                    label: 'End',
                                    value: '${DateTimeHelper.formatDate(event.endDate)} ${DateTimeHelper.formatTime(event.endDate)}',
                                  ),
                                  const Divider(),
                                  _DetailRow(
                                    icon: Icons.location_on,
                                    label: 'Venue',
                                    value: event.venue,
                                  ),
                                  const Divider(),
                                  _DetailRow(
                                    icon: Icons.people,
                                    label: 'Attendees',
                                    value: '${event.currentAttendees}/${event.maxAttendees}',
                                  ),
                                  const Divider(),
                                  _DetailRow(
                                    icon: Icons.category,
                                    label: 'Category',
                                    value: event.categoryName,
                                  ),
                                  const Divider(),
                                  _DetailRow(
                                    icon: Icons.confirmation_number,
                                    label: 'Ticket Type',
                                    value: event.ticketType == TicketType.free ? 'Free' : 'Paid (Rs. ${event.ticketPrice})',
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppDimensions.paddingL),

                          // Committee Actions based on permissions
                          if (committeeMember != null) ...[
                            Text('Your Permissions', style: AppTextStyles.heading3),
                            const SizedBox(height: AppDimensions.paddingM),
                            
                            // Action Buttons
                            if (committeeMember.permissions.contains('view_attendees')) ...[
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.pushNamed(
                                      context,
                                      '/organizer/attendees',
                                      arguments: eventId,
                                    );
                                  },
                                  icon: const Icon(Icons.people),
                                  label: const Text('View Attendees'),
                                ),
                              ),
                              const SizedBox(height: AppDimensions.paddingS),
                            ],
                            
                            if (committeeMember.permissions.contains('checkin')) ...[
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.pushNamed(
                                      context,
                                      '/organizer/qr-scanner',
                                      arguments: eventId,
                                    );
                                  },
                                  icon: const Icon(Icons.qr_code_scanner),
                                  label: const Text('QR Scanner (Check-in)'),
                                ),
                              ),
                              const SizedBox(height: AppDimensions.paddingS),
                            ],

                            if (committeeMember.permissions.contains('edit')) ...[
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Only the organizer can edit event details'),
                                        backgroundColor: AppColors.warning,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.edit),
                                  label: const Text('Edit Event (Organizer Only)'),
                                ),
                              ),
                              const SizedBox(height: AppDimensions.paddingS),
                            ],

                            // Permissions list
                            const SizedBox(height: AppDimensions.paddingM),
                            Card(
                              color: AppColors.background,
                              child: Padding(
                                padding: const EdgeInsets.all(AppDimensions.paddingM),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Your Access Rights',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: AppDimensions.paddingS),
                                    ...committeeMember.permissions.map((permission) {
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.check_circle,
                                              size: 16,
                                              color: AppColors.success,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              _getPermissionName(permission),
                                              style: AppTextStyles.bodySmall,
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _getRoleName(CommitteeRole role) {
    switch (role) {
      case CommitteeRole.coOrganizer:
        return 'Co-Organizer';
      case CommitteeRole.media:
        return 'Media & Photography';
      case CommitteeRole.finance:
        return 'Finance';
      case CommitteeRole.registration:
        return 'Registration';
      case CommitteeRole.marketing:
        return 'Marketing';
      case CommitteeRole.logistics:
        return 'Logistics';
    }
  }

  String _getPermissionName(String permission) {
    switch (permission) {
      case 'view':
        return 'View Event Details';
      case 'edit':
        return 'Edit Event Details (Requires Organizer)';
      case 'view_attendees':
        return 'View Attendees';
      case 'checkin':
        return 'Check-in Attendees';
      case 'manage_committee':
        return 'Manage Committee (Requires Organizer)';
      default:
        return permission;
    }
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: AppDimensions.iconM, color: AppColors.primary),
        const SizedBox(width: AppDimensions.paddingM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.caption),
              Text(value, style: AppTextStyles.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
