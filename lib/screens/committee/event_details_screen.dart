import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/datetime_helper.dart';
import '../shared/loading_widgets.dart';

class CommitteeEventDetailsScreen extends StatelessWidget {
  final String eventId;

  const CommitteeEventDetailsScreen({super.key, required this.eventId});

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
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppDimensions.paddingL),

                      // Committee Actions
                      Text('Your Tasks', style: AppTextStyles.heading3),
                      const SizedBox(height: AppDimensions.paddingM),
                      const Text('Committee task management coming soon'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
