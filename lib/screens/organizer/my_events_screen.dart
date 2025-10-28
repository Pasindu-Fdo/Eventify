import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../services/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../shared/loading_widgets.dart';
import '../shared/event_card.dart';

class MyEventsScreen extends StatefulWidget {
  const MyEventsScreen({super.key});

  @override
  State<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends State<MyEventsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
        title: const Text('My Events'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Completed'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/organizer/create-event');
        },
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<EventModel>>(
        stream: eventService.streamEventsByOrganizer(currentUser.uid),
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

          final allEvents = snapshot.data ?? [];

          return TabBarView(
            controller: _tabController,
            children: [
              _buildEventList(allEvents, null),
              _buildEventList(allEvents, EventStatus.pending),
              _buildEventList(allEvents, EventStatus.approved),
              _buildEventList(allEvents, EventStatus.completed),
              _buildEventList(allEvents, EventStatus.rejected),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEventList(List<EventModel> events, EventStatus? status) {
    var filteredEvents = events;
    if (status != null) {
      filteredEvents = events.where((e) => e.status == status).toList();
    }

    if (filteredEvents.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.event_busy,
        title: status == null ? 'No events yet' : 'No ${status.name} events',
        message: 'Create your first event to get started',
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        (context as Element).markNeedsBuild();
      },
      child: ListView.separated(
        padding: const EdgeInsets.all(AppDimensions.paddingM),
        itemCount: filteredEvents.length,
        separatorBuilder: (context, index) => const SizedBox(height: AppDimensions.paddingM),
        itemBuilder: (context, index) {
          final event = filteredEvents[index];
          return EventCard(
            event: event,
            onTap: () {
              Navigator.pushNamed(
                context,
                '/organizer/event-details',
                arguments: event.id,
              );
            },
          );
        },
      ),
    );
  }
}
