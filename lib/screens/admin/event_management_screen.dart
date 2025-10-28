import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/datetime_helper.dart';
import '../shared/loading_widgets.dart';

class AdminEventManagementScreen extends StatefulWidget {
  const AdminEventManagementScreen({super.key});

  @override
  State<AdminEventManagementScreen> createState() => _AdminEventManagementScreenState();
}

class _AdminEventManagementScreenState extends State<AdminEventManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Management'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Rejected'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search events...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),

          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _EventListView(status: EventStatus.pending, searchQuery: _searchQuery),
                _EventListView(status: EventStatus.approved, searchQuery: _searchQuery),
                _EventListView(status: EventStatus.rejected, searchQuery: _searchQuery),
                _EventListView(searchQuery: _searchQuery),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EventListView extends StatelessWidget {
  final EventStatus? status;
  final String searchQuery;

  const _EventListView({
    this.status,
    this.searchQuery = '',
  });

  @override
  Widget build(BuildContext context) {
    final eventService = Provider.of<EventService>(context, listen: false);

    return StreamBuilder<List<EventModel>>(
      stream: status != null
          ? eventService.streamEventsByStatus(status!)
          : eventService.streamAllEvents(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const CustomLoadingIndicator();
        }

        if (snapshot.hasError) {
          return ErrorStateWidget(
            message: 'Error loading events',
            onRetry: () => (context as Element).markNeedsBuild(),
          );
        }

        var events = snapshot.data ?? [];

        // Apply search filter
        if (searchQuery.isNotEmpty) {
          events = events.where((event) {
            return event.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
                event.description.toLowerCase().contains(searchQuery.toLowerCase()) ||
                event.venue.toLowerCase().contains(searchQuery.toLowerCase());
          }).toList();
        }

        if (events.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.event_busy,
            title: searchQuery.isNotEmpty
                ? 'No events found'
                : status != null
                    ? 'No ${status!.name} events'
                    : 'No events yet',
            message: 'Events will appear here',
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            (context as Element).markNeedsBuild();
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            itemCount: events.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppDimensions.paddingM),
            itemBuilder: (context, index) {
              return _AdminEventCard(event: events[index]);
            },
          ),
        );
      },
    );
  }
}

class _AdminEventCard extends StatelessWidget {
  final EventModel event;

  const _AdminEventCard({required this.event});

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
    final eventService = Provider.of<EventService>(context, listen: false);

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event Image
          if (event.bannerUrl != null)
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppDimensions.radiusM),
                topRight: Radius.circular(AppDimensions.radiusM),
              ),
              child: Image.network(
                event.bannerUrl!,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 150,
                    color: Colors.grey[200],
                    child: const Icon(Icons.broken_image, size: 50),
                  );
                },
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.paddingS,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor().withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                  child: Text(
                    event.status.name.toUpperCase(),
                    style: AppTextStyles.caption.copyWith(
                      color: _getStatusColor(),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.paddingS),

                // Event Title
                Text(
                  event.title,
                  style: AppTextStyles.heading3,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppDimensions.paddingS),

                // Event Details
                Row(
                  children: [
                    Icon(Icons.calendar_today,
                        size: AppDimensions.iconS, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      DateTimeHelper.formatDate(event.startDate),
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(width: AppDimensions.paddingM),
                    Icon(Icons.location_on,
                        size: AppDimensions.iconS, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        event.venue,
                        style: AppTextStyles.caption,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.paddingS),

                // Organizer Info
                Row(
                  children: [
                    Icon(Icons.person,
                        size: AppDimensions.iconS, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      'Organizer ID: ${event.organizerId.substring(0, 8)}...',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),

                // Action Buttons (for pending events)
                if (event.status == EventStatus.pending) ...[
                  const SizedBox(height: AppDimensions.paddingM),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Approve Event'),
                                content: Text('Approve "${event.title}"?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: const Text('Cancel'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text('Approve'),
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true && context.mounted) {
                              try {
                                await eventService.approveEvent(event.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Event approved successfully')),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Error: $e')),
                                  );
                                }
                              }
                            }
                          },
                          icon: const Icon(Icons.check),
                          label: const Text('Approve'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.paddingS),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showRejectDialog(context, eventService),
                          icon: const Icon(Icons.close),
                          label: const Text('Reject'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                // View Details Button
                const SizedBox(height: AppDimensions.paddingS),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/admin/event-details',
                        arguments: event.id,
                      );
                    },
                    child: const Text('View Details'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRejectDialog(BuildContext context, EventService eventService) async {
    final reasonController = TextEditingController();
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Event'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reject "${event.title}"?'),
            const SizedBox(height: AppDimensions.paddingM),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason for rejection',
                hintText: 'Enter reason...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isNotEmpty) {
                Navigator.pop(context, true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await eventService.rejectEvent(event.id, reasonController.text.trim());
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Event rejected')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
    
    reasonController.dispose();
  }
}
