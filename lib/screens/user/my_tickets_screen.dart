import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../services/auth_service.dart';
import '../../services/ticket_service.dart';
import '../../models/ticket_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/datetime_helper.dart';
import '../shared/loading_widgets.dart';

class MyTicketsScreen extends StatelessWidget {
  const MyTicketsScreen({super.key});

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

  String _getStatusText(TicketStatus status) {
    return status.toString().split('.').last.toUpperCase();
  }

  void _showQRCode(BuildContext context, TicketModel ticket) {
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

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimensions.paddingL),
                child: Column(
                  children: [
                    Text(
                      ticket.eventTitle,
                      style: AppTextStyles.heading2,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppDimensions.paddingL),

                    // QR Code
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.paddingL),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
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
                    const SizedBox(height: AppDimensions.paddingL),

                    // Ticket Details
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppDimensions.paddingM),
                        child: Column(
                          children: [
                            _InfoRow(
                              icon: Icons.person,
                              label: 'Name',
                              value: ticket.userName,
                            ),
                            const Divider(),
                            _InfoRow(
                              icon: Icons.email,
                              label: 'Email',
                              value: ticket.userEmail,
                            ),
                            const Divider(),
                            _InfoRow(
                              icon: Icons.confirmation_number,
                              label: 'Ticket ID',
                              value: ticket.id,
                            ),
                            const Divider(),
                            _InfoRow(
                              icon: Icons.info_outline,
                              label: 'Status',
                              value: _getStatusText(ticket.status),
                              valueColor: _getStatusColor(ticket.status),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppDimensions.paddingM),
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
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final ticketService = context.read<TicketService>();
    final user = authService.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please login to view your tickets'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tickets'),
      ),
      body: StreamBuilder<List<TicketModel>>(
        stream: ticketService.streamUserTickets(user.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorStateWidget(
              message: snapshot.error.toString(),
              onRetry: () {},
            );
          }

          if (!snapshot.hasData) {
            return const CustomLoadingIndicator(
              message: 'Loading tickets...',
            );
          }

          final tickets = snapshot.data!;

          if (tickets.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.confirmation_num_outlined,
              title: 'No Tickets',
              message: 'You haven\'t registered for any events yet.',
              action: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('Browse Events'),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            itemCount: tickets.length,
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              final statusColor = _getStatusColor(ticket.status);

              return Card(
                margin: const EdgeInsets.only(bottom: AppDimensions.paddingM),
                child: InkWell(
                  onTap: ticket.status == TicketStatus.cancelled
                      ? null
                      : () => _showQRCode(context, ticket),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.paddingM),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Event Title and Status
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                ticket.eventTitle,
                                style: AppTextStyles.heading3,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.paddingS,
                                vertical: AppDimensions.paddingXS,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                              ),
                              child: Text(
                                _getStatusText(ticket.status),
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.paddingM),

                        // Ticket Details
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: AppDimensions.iconS,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: AppDimensions.paddingS),
                            Text(
                              'Purchased: ${DateTimeHelper.formatDate(ticket.purchaseDate)}',
                              style: AppTextStyles.bodySmall,
                            ),
                          ],
                        ),

                        if (ticket.price > 0) ...[
                          const SizedBox(height: AppDimensions.paddingS),
                          Row(
                            children: [
                              Icon(
                                Icons.payment,
                                size: AppDimensions.iconS,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: AppDimensions.paddingS),
                              Text(
                                'Rs. ${ticket.price.toStringAsFixed(2)}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],

                        if (ticket.checkInDate != null) ...[
                          const SizedBox(height: AppDimensions.paddingS),
                          Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: AppDimensions.iconS,
                                color: AppColors.success,
                              ),
                              const SizedBox(width: AppDimensions.paddingS),
                              Text(
                                'Checked in: ${DateTimeHelper.formatDateTime(ticket.checkInDate!)}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.success,
                                ),
                              ),
                            ],
                          ),
                        ],

                        if (ticket.status != TicketStatus.cancelled) ...[
                          const SizedBox(height: AppDimensions.paddingM),
                          OutlinedButton.icon(
                            onPressed: () => _showQRCode(context, ticket),
                            icon: const Icon(Icons.qr_code),
                            label: const Text('Show QR Code'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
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
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w500,
                  color: valueColor,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
