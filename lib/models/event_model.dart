import 'package:cloud_firestore/cloud_firestore.dart';

enum EventStatus {
  pending,
  approved,
  rejected,
  cancelled,
  completed,
}

enum TicketType {
  free,
  paid,
}

class EventModel {
  final String id;
  final String title;
  final String description;
  final String organizerId;
  final String organizerName;
  final String categoryId;
  final String categoryName;
  final String? bannerUrl;
  final String venue;
  final DateTime startDate;
  final DateTime endDate;
  final EventStatus status;
  final TicketType ticketType;
  final double ticketPrice;
  final int maxAttendees;
  final int currentAttendees;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? rejectionReason;
  final Map<String, dynamic>? metadata;

  EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.organizerId,
    required this.organizerName,
    required this.categoryId,
    required this.categoryName,
    this.bannerUrl,
    required this.venue,
    required this.startDate,
    required this.endDate,
    this.status = EventStatus.pending,
    this.ticketType = TicketType.free,
    this.ticketPrice = 0.0,
    this.maxAttendees = 100,
    this.currentAttendees = 0,
    this.tags = const [],
    required this.createdAt,
    required this.updatedAt,
    this.rejectionReason,
    this.metadata,
  });

  factory EventModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return EventModel(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      organizerId: data['organizerId'] ?? '',
      organizerName: data['organizerName'] ?? '',
      categoryId: data['categoryId'] ?? '',
      categoryName: data['categoryName'] ?? '',
      bannerUrl: data['bannerUrl'],
      venue: data['venue'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      status: EventStatus.values.firstWhere(
        (e) => e.toString() == 'EventStatus.${data['status']}',
        orElse: () => EventStatus.pending,
      ),
      ticketType: TicketType.values.firstWhere(
        (e) => e.toString() == 'TicketType.${data['ticketType']}',
        orElse: () => TicketType.free,
      ),
      ticketPrice: (data['ticketPrice'] ?? 0.0).toDouble(),
      maxAttendees: data['maxAttendees'] ?? 100,
      currentAttendees: data['currentAttendees'] ?? 0,
      tags: List<String>.from(data['tags'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      rejectionReason: data['rejectionReason'],
      metadata: data['metadata'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'organizerId': organizerId,
      'organizerName': organizerName,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'bannerUrl': bannerUrl,
      'venue': venue,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'status': status.toString().split('.').last,
      'ticketType': ticketType.toString().split('.').last,
      'ticketPrice': ticketPrice,
      'maxAttendees': maxAttendees,
      'currentAttendees': currentAttendees,
      'tags': tags,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'rejectionReason': rejectionReason,
      'metadata': metadata,
    };
  }

  EventModel copyWith({
    String? id,
    String? title,
    String? description,
    String? organizerId,
    String? organizerName,
    String? categoryId,
    String? categoryName,
    String? bannerUrl,
    String? venue,
    DateTime? startDate,
    DateTime? endDate,
    EventStatus? status,
    TicketType? ticketType,
    double? ticketPrice,
    int? maxAttendees,
    int? currentAttendees,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? rejectionReason,
    Map<String, dynamic>? metadata,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      organizerId: organizerId ?? this.organizerId,
      organizerName: organizerName ?? this.organizerName,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      venue: venue ?? this.venue,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      ticketType: ticketType ?? this.ticketType,
      ticketPrice: ticketPrice ?? this.ticketPrice,
      maxAttendees: maxAttendees ?? this.maxAttendees,
      currentAttendees: currentAttendees ?? this.currentAttendees,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      metadata: metadata ?? this.metadata,
    );
  }

  bool get isUpcoming => DateTime.now().isBefore(startDate);
  bool get isOngoing => DateTime.now().isAfter(startDate) && DateTime.now().isBefore(endDate);
  bool get isCompleted => DateTime.now().isAfter(endDate);
  bool get isFull => currentAttendees >= maxAttendees;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EventModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
