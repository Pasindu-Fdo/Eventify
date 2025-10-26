import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/event_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/datetime_helper.dart';

class EventCard extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;
  final Widget? trailing;

  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.trailing,
  });

  Color _getStatusColor() {
    switch (event.status) {
      case EventStatus.pending:
        return AppColors.warning;
      case EventStatus.approved:
        return AppColors.success;
      case EventStatus.rejected:
        return AppColors.error;
      case EventStatus.cancelled:
        return AppColors.textSecondary;
      case EventStatus.completed:
        return AppColors.info;
    }
  }

  String _getStatusText() {
    return event.status.toString().split('.').last.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingM,
        vertical: AppDimensions.paddingS,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event Banner
            if (event.bannerUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppDimensions.radiusL),
                ),
                child: CachedNetworkImage(
                  imageUrl: event.bannerUrl!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    height: 180,
                    color: AppColors.background,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 180,
                    color: AppColors.background,
                    child: const Icon(Icons.event, size: 48),
                  ),
                ),
              )
            else
              Container(
                height: 180,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppDimensions.radiusL),
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.event,
                    size: 64,
                    color: AppColors.primary.withOpacity(0.5),
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingM),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Badge and Title Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.paddingS,
                          vertical: AppDimensions.paddingXS,
                        ),
                        decoration: BoxDecoration(
                          color: _getStatusColor().withOpacity(0.1),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                        ),
                        child: Text(
                          _getStatusText(),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: _getStatusColor(),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.paddingS),
                      Expanded(
                        child: Text(
                          event.categoryName,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.primary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (trailing != null) trailing!,
                    ],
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

                  // Event Description
                  Text(
                    event.description,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppDimensions.paddingM),

                  // Event Details
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: AppDimensions.iconS,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppDimensions.paddingS),
                      Expanded(
                        child: Text(
                          DateTimeHelper.formatDate(event.startDate),
                          style: AppTextStyles.bodySmall,
                        ),
                      ),
                      Icon(
                        Icons.access_time,
                        size: AppDimensions.iconS,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppDimensions.paddingS),
                      Text(
                        DateTimeHelper.formatTime(event.startDate),
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.paddingS),

                  // Venue and Attendees
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: AppDimensions.iconS,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppDimensions.paddingS),
                      Expanded(
                        child: Text(
                          event.venue,
                          style: AppTextStyles.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        Icons.people,
                        size: AppDimensions.iconS,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppDimensions.paddingS),
                      Text(
                        '${event.currentAttendees}/${event.maxAttendees}',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),

                  // Price (if paid event)
                  if (event.ticketType == TicketType.paid) ...[
                    const SizedBox(height: AppDimensions.paddingS),
                    Row(
                      children: [
                        Icon(
                          Icons.payment,
                          size: AppDimensions.iconS,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: AppDimensions.paddingS),
                        Text(
                          'Rs. ${event.ticketPrice.toStringAsFixed(2)}',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
