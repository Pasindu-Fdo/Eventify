import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../services/event_service.dart';
import '../../services/ticket_service.dart';
import '../../services/auth_service.dart';
import '../../services/email_service.dart';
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

  void _showTicketQRCode(BuildContext context, TicketModel ticket, String eventTitle) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppDimensions.radiusXL),
          ),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.symmetric(vertical: AppDimensions.paddingM),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textHint,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingL),
              child: Column(
                children: [
                  const Icon(
                    Icons.confirmation_number,
                    size: 48,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: AppDimensions.paddingM),
                  Text(
                    'Your Ticket',
                    style: AppTextStyles.heading2,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.paddingS),
                  Text(
                    eventTitle,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.paddingXL),

                  // QR Code
                  Container(
                    padding: const EdgeInsets.all(AppDimensions.paddingL),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                      border: Border.all(color: Colors.grey.shade300, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: QrImageView(
                      data: ticket.qrCode,
                      version: QrVersions.auto,
                      size: 220,
                      backgroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.paddingXL),

                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.paddingM,
                      vertical: AppDimensions.paddingS,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(ticket.status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getStatusIcon(ticket.status),
                          color: _getStatusColor(ticket.status),
                          size: 20,
                        ),
                        const SizedBox(width: AppDimensions.paddingS),
                        Text(
                          _getStatusText(ticket.status),
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: _getStatusColor(ticket.status),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.paddingL),

                  Text(
                    'Show this QR code at the event entrance',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.pending:
        return AppColors.warning;
      case TicketStatus.confirmed:
        return AppColors.success;
      case TicketStatus.cancelled:
        return AppColors.error;
      case TicketStatus.checkedIn:
        return AppColors.info;
    }
  }

  IconData _getStatusIcon(TicketStatus status) {
    switch (status) {
      case TicketStatus.pending:
        return Icons.pending;
      case TicketStatus.confirmed:
        return Icons.check_circle;
      case TicketStatus.cancelled:
        return Icons.cancel;
      case TicketStatus.checkedIn:
        return Icons.login;
    }
  }

  String _getStatusText(TicketStatus status) {
    switch (status) {
      case TicketStatus.pending:
        return 'Pending Payment';
      case TicketStatus.confirmed:
        return 'Confirmed';
      case TicketStatus.cancelled:
        return 'Cancelled';
      case TicketStatus.checkedIn:
        return 'Checked In';
    }
  }

  Future<void> _handleRSVP(BuildContext context, EventModel event) async {
    final authService = context.read<AuthService>();
    final ticketService = context.read<TicketService>();
    final eventService = context.read<EventService>();
    final emailService = EmailService();  // Create email service instance
    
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
        userName: userProfile.name,
        userEmail: userProfile.email,
        qrCode: qrCode,
        price: event.ticketPrice,
        purchaseDate: DateTime.now(),
        status: event.ticketType == TicketType.free
            ? TicketStatus.confirmed
            : TicketStatus.pending,
      );

      final ticketId = await ticketService.createTicket(ticket);
      await eventService.incrementAttendeeCount(event.id);

      // Send ticket email to user
      // Note: This requires Firebase Email Extension or Cloud Function setup
      try {
        await emailService.sendTicketEmail(
          ticket: ticket.copyWith(id: ticketId),  // Use the created ticket ID
          event: event,
          user: userProfile,
        );
      } catch (emailError) {
        // Log but don't fail the registration if email fails
        print('Email sending failed: $emailError');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              event.ticketType == TicketType.free
                  ? 'Successfully registered! Check your email for ticket details.'
                  : 'Ticket purchased! Check your email for confirmation.',
            ),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 4),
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

                      // Gallery Button
                      const SizedBox(height: AppDimensions.paddingL),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pushNamed(
                              context,
                              '/user/gallery',
                              arguments: event.id,
                            );
                          },
                          icon: const Icon(Icons.photo_library),
                          label: const Text('View Event Gallery'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppDimensions.paddingM,
                            ),
                          ),
                        ),
                      ),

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
                            ? Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: ElevatedButton.icon(
                                      onPressed: null,
                                      icon: const Icon(Icons.check_circle, size: 20),
                                      label: const Text(
                                        'Registered',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 50),
                                        backgroundColor: AppColors.success,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppDimensions.paddingS),
                                  Expanded(
                                    flex: 1,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _showTicketQRCode(
                                        context,
                                        ticketSnapshot.data!,
                                        event.title,
                                      ),
                                      icon: const Icon(Icons.qr_code_2, size: 20),
                                      label: const Text('QR'),
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 50),
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                      ),
                                    ),
                                  ),
                                ],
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
