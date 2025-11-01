import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/ticket_model.dart';
import '../../models/event_model.dart';
import '../../services/ticket_service.dart';
import '../../services/event_service.dart';
import '../../services/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/datetime_helper.dart';
import '../shared/loading_widgets.dart';

class AttendeesScreen extends StatefulWidget {
  final String? eventId; // Optional: if null, shows all events' attendees

  const AttendeesScreen({super.key, this.eventId});

  @override
  State<AttendeesScreen> createState() => _AttendeesScreenState();
}

class _AttendeesScreenState extends State<AttendeesScreen> {
  String _searchQuery = '';
  TicketStatus? _filterStatus;

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final ticketService = Provider.of<TicketService>(context, listen: false);
    final eventService = Provider.of<EventService>(context, listen: false);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please login')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.eventId != null ? 'Event Attendees' : 'All Attendees'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by name or email...',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),

          // Filter chip
          if (_filterStatus != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingM),
              child: Chip(
                label: Text('Status: ${_filterStatus!.name}'),
                onDeleted: () {
                  setState(() {
                    _filterStatus = null;
                  });
                },
              ),
            ),

          // Attendees list
          Expanded(
            child: widget.eventId != null
                ? _buildEventAttendees(ticketService, widget.eventId!)
                : _buildAllAttendees(eventService, ticketService, currentUser.uid),
          ),
        ],
      ),
    );
  }

  Widget _buildEventAttendees(TicketService ticketService, String eventId) {
    return StreamBuilder<List<TicketModel>>(
      stream: ticketService.streamEventTickets(eventId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const CustomLoadingIndicator();
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        var tickets = snapshot.data ?? [];
        tickets = _applyFilters(tickets);

        if (tickets.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline, size: 64, color: AppColors.textSecondary),
                SizedBox(height: AppDimensions.paddingM),
                Text('No attendees found', style: AppTextStyles.bodyLarge),
              ],
            ),
          );
        }

        return _buildAttendeesList(tickets);
      },
    );
  }

  Widget _buildAllAttendees(EventService eventService, TicketService ticketService, String organizerId) {
    return StreamBuilder<List<EventModel>>(
      stream: eventService.streamEventsByOrganizer(organizerId),
      builder: (context, eventsSnapshot) {
        if (eventsSnapshot.connectionState == ConnectionState.waiting) {
          return const CustomLoadingIndicator();
        }

        final events = eventsSnapshot.data ?? [];
        if (events.isEmpty) {
          return const Center(child: Text('No events found'));
        }

        // Combine tickets from all events
        return StreamBuilder<List<List<TicketModel>>>(
          stream: Stream.value(events).asyncMap((events) async {
            final allTickets = <List<TicketModel>>[];
            for (var event in events) {
              final tickets = await ticketService.streamEventTickets(event.id).first;
              allTickets.add(tickets);
            }
            return allTickets;
          }),
          builder: (context, ticketsSnapshot) {
            if (ticketsSnapshot.connectionState == ConnectionState.waiting) {
              return const CustomLoadingIndicator();
            }

            var allTickets = ticketsSnapshot.data?.expand((list) => list).toList() ?? [];
            allTickets = _applyFilters(allTickets);

            if (allTickets.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.people_outline, size: 64, color: AppColors.textSecondary),
                    SizedBox(height: AppDimensions.paddingM),
                    Text('No attendees found', style: AppTextStyles.bodyLarge),
                  ],
                ),
              );
            }

            return _buildAttendeesList(allTickets);
          },
        );
      },
    );
  }

  List<TicketModel> _applyFilters(List<TicketModel> tickets) {
    var filtered = tickets;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((ticket) {
        return ticket.userName.toLowerCase().contains(_searchQuery) ||
               ticket.userEmail.toLowerCase().contains(_searchQuery);
      }).toList();
    }

    // Apply status filter
    if (_filterStatus != null) {
      filtered = filtered.where((ticket) => ticket.status == _filterStatus).toList();
    }

    return filtered;
  }

  Widget _buildAttendeesList(List<TicketModel> tickets) {
    // Group by status for better organization
    final stats = {
      'total': tickets.length,
      'confirmed': tickets.where((t) => t.status == TicketStatus.confirmed).length,
      'checkedIn': tickets.where((t) => t.status == TicketStatus.checkedIn).length,
      'pending': tickets.where((t) => t.status == TicketStatus.pending).length,
      'cancelled': tickets.where((t) => t.status == TicketStatus.cancelled).length,
    };

    return Column(
      children: [
        // Stats cards
        Container(
          padding: const EdgeInsets.all(AppDimensions.paddingM),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatChip('Total', stats['total']!, AppColors.primary),
              _StatChip('Confirmed', stats['confirmed']!, AppColors.success),
              _StatChip('Checked In', stats['checkedIn']!, AppColors.info),
              _StatChip('Pending', stats['pending']!, AppColors.warning),
            ],
          ),
        ),

        const Divider(),

        // List
        Expanded(
          child: ListView.builder(
            itemCount: tickets.length,
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              return _AttendeeCard(ticket: ticket);
            },
          ),
        ),
      ],
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('All'),
              leading: Radio<TicketStatus?>(
                value: null,
                groupValue: _filterStatus,
                onChanged: (value) {
                  setState(() => _filterStatus = value);
                  Navigator.pop(context);
                },
              ),
            ),
            ...TicketStatus.values.map((status) {
              return ListTile(
                title: Text(status.name),
                leading: Radio<TicketStatus?>(
                  value: status,
                  groupValue: _filterStatus,
                  onChanged: (value) {
                    setState(() => _filterStatus = value);
                    Navigator.pop(context);
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatChip(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: AppTextStyles.heading3.copyWith(color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTextStyles.bodySmall,
        ),
      ],
    );
  }
}

class _AttendeeCard extends StatefulWidget {
  final TicketModel ticket;

  const _AttendeeCard({required this.ticket});

  @override
  State<_AttendeeCard> createState() => _AttendeeCardState();
}

class _AttendeeCardState extends State<_AttendeeCard> {
  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(widget.ticket.status);
    final statusIcon = _getStatusIcon(widget.ticket.status);

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingM,
        vertical: AppDimensions.paddingS,
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withOpacity(0.2),
          child: Icon(statusIcon, color: statusColor),
        ),
        title: Text(widget.ticket.userName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.ticket.userEmail),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.event, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    widget.ticket.eventTitle,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.ticket.status.name.toUpperCase(),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Purchased: ${DateTimeHelper.formatDate(widget.ticket.purchaseDate)}',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (widget.ticket.checkInDate != null) ...[
              const SizedBox(height: 4),
              Text(
                'Checked in: ${DateTimeHelper.formatDateTime(widget.ticket.checkInDate!)}',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.success),
              ),
            ],
          ],
        ),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'view',
              child: Row(
                children: [
                  Icon(Icons.visibility),
                  SizedBox(width: 8),
                  Text('View QR Code'),
                ],
              ),
            ),
            if (widget.ticket.status != TicketStatus.checkedIn)
              const PopupMenuItem(
                value: 'checkin',
                child: Row(
                  children: [
                    Icon(Icons.check_circle),
                    SizedBox(width: 8),
                    Text('Check In'),
                  ],
                ),
              ),
            if (widget.ticket.status != TicketStatus.cancelled)
              const PopupMenuItem(
                value: 'cancel',
                child: Row(
                  children: [
                    Icon(Icons.cancel, color: AppColors.error),
                    SizedBox(width: 8),
                    Text('Cancel Ticket'),
                  ],
                ),
              ),
          ],
          onSelected: (value) => _handleAction(context, value.toString(), widget.ticket),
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
        return Icons.done_all;
    }
  }

  void _handleAction(BuildContext context, String action, TicketModel ticket) {
    final ticketService = Provider.of<TicketService>(context, listen: false);

    switch (action) {
      case 'view':
        _showQRCode(context, ticket);
        break;
      case 'checkin':
        _checkInAttendee(context, ticketService, ticket);
        break;
      case 'cancel':
        _cancelTicket(context, ticketService, ticket);
        break;
    }
  }

  void _showQRCode(BuildContext context, TicketModel ticket) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ticket QR Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppDimensions.paddingM),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.textSecondary),
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              ),
              child: QrImageView(
                data: ticket.qrCode,
                version: QrVersions.auto,
                size: 250.0,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: AppDimensions.paddingM),
            Text(
              ticket.userName,
              style: AppTextStyles.heading3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              ticket.userEmail,
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.paddingM),
            Container(
              padding: const EdgeInsets.all(AppDimensions.paddingS),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
              ),
              child: Text(
                'Code: ${ticket.qrCode.substring(0, 20)}...',
                style: AppTextStyles.bodySmall.copyWith(
                  fontFamily: 'monospace',
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _checkInAttendee(BuildContext context, TicketService ticketService, TicketModel ticket) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUser = authService.currentUser;
    
    // Find the card's state and set loading
    try {
      await ticketService.checkInTicket(ticket.id, currentUser?.uid ?? 'unknown');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Attendee checked in successfully')),
        );
        // Add small delay to ensure Firestore listener propagates
        await Future.delayed(const Duration(milliseconds: 500));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _cancelTicket(BuildContext context, TicketService ticketService, TicketModel ticket) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Ticket'),
        content: const Text('Are you sure you want to cancel this ticket?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await ticketService.cancelTicket(ticket.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Ticket cancelled successfully')),
          );
          // Add small delay to ensure Firestore listener propagates
          await Future.delayed(const Duration(milliseconds: 500));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }
}
