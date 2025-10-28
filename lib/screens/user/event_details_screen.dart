import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/event_service.dart';
import '../../services/ticket_service.dart';
import '../../services/auth_service.dart';
import '../../models/event_model.dart';
import '../../models/ticket_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/datetime_helper.dart';
import '../shared/loading_widgets.dart';

class EventDetailsScreen extends StatefulWidget {
  final String eventId;

  const EventDetailsScreen({
    super.key,
    required this.eventId,
  });

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  bool _isRSVPing = false;

  Future<void> _handleRSVP(BuildContext context, EventModel event) async {
    final authService = context.read<AuthService>();
    final ticketService = context.read<TicketService>();
    final eventService = context.read<EventService>();
    
    final user = authService.currentUser;
    if (user == null) return;

    final userProfile = await authService.getUserProfile(user.uid);
    if (userProfile == null) return;

    setState(() => _isRSVPing = true);

    try {
      // Check if already has ticket
      final existingTicket = await ticketService.getUserEventTicket(
        user.uid,
        event.id,
      );

      if (existingTicket != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You have already registered for this event'),
              backgroundColor: AppColors.warning,
            ),
          );
        }
        return;
      }

      // Check if event is full
      if (event.isFull) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sorry, this event is full'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      // Create ticket
      final qrCode = ticketService.generateQRCode(event.id, user.uid);
      final ticket = TicketModel(
        id: '',
        eventId: event.id,
        eventTitle: event.title,
        userId: user.uid,
        userName:                           userProfile.name,
        userEmail: userProfile.email,
        qrCode: qrCode,
        price: event.ticketPrice,
        purchaseDate: DateTime.now(),
        status: event.ticketType == TicketType.free
            ? TicketStatus.confirmed
            : TicketStatus.pending,
      );

      await ticketService.createTicket(ticket);
      await eventService.incrementAttendeeCount(event.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              event.ticketType == TicketType.free
                  ? 'Successfully registered for event!'
                  : 'Ticket purchased successfully!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to register: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRSVPing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventService = context.read<EventService>();
    final authService = context.read<AuthService>();
    final ticketService = context.read<TicketService>();
    final user = authService.currentUser;

    return Scaffold(
      body: StreamBuilder<EventModel?>(
        stream: eventService.streamEventById(widget.eventId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorStateWidget(
              message: snapshot.error.toString(),
              onRetry: () => setState(() {}),
            );
          }

          if (!snapshot.hasData) {
            return const CustomLoadingIndicator(
              message: 'Loading event details...',
            );
          }

          final event = snapshot.data;
          if (event == null) {
            return const EmptyStateWidget(
              icon: Icons.event_busy,
              title: 'Event Not Found',
              message: 'This event may have been removed.',
            );
          }

          return CustomScrollView(
            slivers: [
              // App Bar with Image
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    event.title,
                    style: const TextStyle(
                      shadows: [
                        Shadow(
                          offset: Offset(0, 1),
                          blurRadius: 3,
                          color: Colors.black45,
                        ),
                      ],
                    ),
                  ),
                  background: event.bannerUrl != null
                      ? CachedNetworkImage(
                          imageUrl: event.bannerUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: AppColors.background,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: AppColors.primary.withOpacity(0.1),
                            child: const Icon(Icons.event, size: 64),
                          ),
                        )
                      : Container(
                          color: AppColors.primary.withOpacity(0.1),
                          child: const Icon(Icons.event, size: 64),
                        ),
                ),
              ),

              // Event Details
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.paddingL),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category and Status
                      Row(
                        children: [
                          Chip(
                            label: Text(event.categoryName),
                            backgroundColor: AppColors.primary.withOpacity(0.1),
                            labelStyle: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.paddingS),
                          if (event.ticketType == TicketType.paid)
                            Chip(
                              label: Text('Rs. ${event.ticketPrice.toStringAsFixed(2)}'),
                              backgroundColor: AppColors.accent.withOpacity(0.1),
                              labelStyle: const TextStyle(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.paddingL),

                      // Description
                      Text('About', style: AppTextStyles.heading3),
                      const SizedBox(height: AppDimensions.paddingS),
                      Text(
                        event.description,
                        style: AppTextStyles.bodyMedium,
                      ),
                      const SizedBox(height: AppDimensions.paddingL),

                      // Event Details Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppDimensions.paddingM),
                          child: Column(
                            children: [
                              _DetailRow(
                                icon: Icons.calendar_today,
                                label: 'Date',
                                value: DateTimeHelper.formatDateRange(
                                  event.startDate,
                                  event.endDate,
                                ),
                              ),
                              const Divider(),
                              _DetailRow(
                                icon: Icons.access_time,
                                label: 'Time',
                                value: '${DateTimeHelper.formatTime(event.startDate)} - ${DateTimeHelper.formatTime(event.endDate)}',
                              ),
                              const Divider(),
                              _DetailRow(
                                icon: Icons.location_on,
                                label: 'Venue',
                                value: event.venue,
                              ),
                              const Divider(),
                              _DetailRow(
                                icon: Icons.person,
                                label: 'Organizer',
                                value: event.organizerName,
                              ),
                              const Divider(),
                              _DetailRow(
                                icon: Icons.people,
                                label: 'Attendees',
                                value: '${event.currentAttendees} / ${event.maxAttendees}',
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Tags
                      if (event.tags.isNotEmpty) ...[
                        const SizedBox(height: AppDimensions.paddingL),
                        Text('Tags', style: AppTextStyles.heading3),
                        const SizedBox(height: AppDimensions.paddingS),
                        Wrap(
                          spacing: AppDimensions.paddingS,
                          runSpacing: AppDimensions.paddingS,
                          children: event.tags.map((tag) {
                            return Chip(
                              label: Text(tag),
                              backgroundColor: AppColors.background,
                            );
                          }).toList(),
                        ),
                      ],

                      const SizedBox(height: 100), // Space for button
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),

      // RSVP/Buy Ticket Button
      bottomSheet: user != null
          ? StreamBuilder<EventModel?>(
              stream: eventService.streamEventById(widget.eventId),
              builder: (context, eventSnapshot) {
                if (!eventSnapshot.hasData) return const SizedBox();
                
                final event = eventSnapshot.data!;
                
                return StreamBuilder<TicketModel?>(
                  stream: ticketService.streamUserTickets(user.uid).map(
                    (tickets) => tickets.where((t) => t.eventId == widget.eventId).firstOrNull,
                  ),
                  builder: (context, ticketSnapshot) {
                    final hasTicket = ticketSnapshot.data != null;
                    
                    return Container(
                      padding: const EdgeInsets.all(AppDimensions.paddingL),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, -5),
                          ),
                        ],
                      ),
                      child: SafeArea(
                        child: hasTicket
                            ? ElevatedButton.icon(
                                onPressed: null,
                                icon: const Icon(Icons.check_circle),
                                label: const Text('Already Registered'),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 50),
                                  backgroundColor: AppColors.success,
                                ),
                              )
                            : ElevatedButton(
                                onPressed: _isRSVPing || event.isFull
                                    ? null
                                    : () => _handleRSVP(context, event),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 50),
                                ),
                                child: _isRSVPing
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      )
                                    : Text(
                                        event.isFull
                                            ? 'Event Full'
                                            : event.ticketType == TicketType.free
                                                ? 'RSVP (Free)'
                                                : 'Buy Ticket - Rs. ${event.ticketPrice.toStringAsFixed(2)}',
                                      ),
                              ),
                      ),
                    );
                  },
                );
              },
            )
          : null,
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
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: AppDimensions.paddingM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
