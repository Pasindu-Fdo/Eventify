import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../models/committee_model.dart';
import '../../services/event_service.dart';
import '../../services/committee_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/datetime_helper.dart';
import '../shared/loading_widgets.dart';

class OrganizerEventDetailsScreen extends StatelessWidget {
  final String eventId;

  const OrganizerEventDetailsScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context) {
    final eventService = Provider.of<EventService>(context, listen: false);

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
                      // Status Badge
                      _StatusBadge(status: event.status),
                      const SizedBox(height: AppDimensions.paddingL),

                      // Quick Stats
                      _QuickStats(event: event),
                      const SizedBox(height: AppDimensions.paddingL),

                      // Description
                      Text('Description', style: AppTextStyles.heading3),
                      const SizedBox(height: AppDimensions.paddingS),
                      Text(event.description, style: AppTextStyles.bodyMedium),
                      const SizedBox(height: AppDimensions.paddingL),

                      // Event Details
                      _EventDetailsCard(event: event),
                      const SizedBox(height: AppDimensions.paddingL),

                      // Action Buttons
                      _ActionButtons(event: event),
                      const SizedBox(height: AppDimensions.paddingL),

                      // Committee Section
                      _CommitteeSection(eventId: eventId),
                    ],
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: event.status == EventStatus.approved
              ? FloatingActionButton.extended(
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      '/organizer/qr-scanner',
                      arguments: event.id,
                    );
                  },
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan QR'),
                )
              : null,
        );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final EventStatus status;

  const _StatusBadge({required this.status});

  Color get color {
    switch (status) {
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
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingM,
        vertical: AppDimensions.paddingS,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: AppTextStyles.bodyLarge.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _QuickStats extends StatelessWidget {
  final EventModel event;

  const _QuickStats({required this.event});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatItem(
            icon: Icons.people,
            label: 'Attendees',
            value: '${event.currentAttendees}/${event.maxAttendees}',
          ),
        ),
        Expanded(
          child: _StatItem(
            icon: Icons.confirmation_number,
            label: 'Type',
            value: event.ticketType.name,
          ),
        ),
        if (event.ticketType == TicketType.paid)
          Expanded(
            child: _StatItem(
              icon: Icons.attach_money,
              label: 'Price',
              value: '\$${event.ticketPrice}',
            ),
          ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingM),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(height: AppDimensions.paddingS),
            Text(value, style: AppTextStyles.heading3),
            Text(label, style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}

class _EventDetailsCard extends StatelessWidget {
  final EventModel event;

  const _EventDetailsCard({required this.event});

  @override
  Widget build(BuildContext context) {
    return Card(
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
          ],
        ),
      ),
    );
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

class _ActionButtons extends StatelessWidget {
  final EventModel event;

  const _ActionButtons({required this.event});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (event.status == EventStatus.approved) ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                // Navigate to attendees screen
                Navigator.pushNamed(
                  context,
                  '/organizer/attendees',
                  arguments: event.id,
                );
              },
              icon: const Icon(Icons.people),
              label: const Text('View Attendees'),
            ),
          ),
          const SizedBox(height: AppDimensions.paddingS),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                // Navigate to gallery
                Navigator.pushNamed(
                  context,
                  '/organizer/gallery',
                  arguments: event.id,
                );
              },
              icon: const Icon(Icons.photo_library),
              label: const Text('Event Gallery'),
            ),
          ),
        ],
      ],
    );
  }
}

class _CommitteeSection extends StatelessWidget {
  final String eventId;

  const _CommitteeSection({required this.eventId});

  @override
  Widget build(BuildContext context) {
    final committeeService = Provider.of<CommitteeService>(context, listen: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Committee Members', style: AppTextStyles.heading3),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      '/organizer/committee',
                      arguments: eventId,
                    );
                  },
                  icon: const Icon(Icons.visibility),
                  label: const Text('View All'),
                ),
                TextButton.icon(
                  onPressed: () {
                    _showAddMemberDialog(context, committeeService);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.paddingM),
        StreamBuilder<List<CommitteeMember>>(
          stream: committeeService.streamEventCommittee(eventId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const CustomLoadingIndicator();
            }

            final members = snapshot.data ?? [];

            if (members.isEmpty) {
              return const Text('No committee members yet');
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: members.length,
              itemBuilder: (context, index) {
                final member = members[index];
                return ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(member.userName),
                  subtitle: Text(member.role.name),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () async {
                      await committeeService.removeCommitteeMember(member.id);
                    },
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  void _showAddMemberDialog(BuildContext context, CommitteeService committeeService) {
    final emailController = TextEditingController();
    CommitteeRole selectedRole = CommitteeRole.coOrganizer;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add Committee Member'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'User Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppDimensions.paddingM),
              DropdownButtonFormField<CommitteeRole>(
                value: selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  border: OutlineInputBorder(),
                ),
                items: CommitteeRole.values.map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Text(role.name),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedRole = value!;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                // In real app, would lookup user by email first
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Feature requires user lookup implementation')),
                );
                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}
