import 'package:cloud_firestore/cloud_firestore.dart';

enum TicketStatus {
  pending,
  confirmed,
  cancelled,
  checkedIn,
}

class TicketModel {
  final String id;
  final String eventId;
  final String eventTitle;
  final String userId;
  final String userName;
  final String userEmail;
  final TicketStatus status;
  final String qrCode;
  final double price;
  final DateTime purchaseDate;
  final DateTime? checkInDate;
  final String? checkInBy;
  final String? paymentId;
  final Map<String, dynamic>? metadata;

  TicketModel({
    required this.id,
    required this.eventId,
    required this.eventTitle,
    required this.userId,
    required this.userName,
    required this.userEmail,
    this.status = TicketStatus.pending,
    required this.qrCode,
    this.price = 0.0,
    required this.purchaseDate,
    this.checkInDate,
    this.checkInBy,
    this.paymentId,
    this.metadata,
  });

  factory TicketModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TicketModel(
      id: doc.id,
      eventId: data['eventId'] ?? '',
      eventTitle: data['eventTitle'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      userEmail: data['userEmail'] ?? '',
      status: TicketStatus.values.firstWhere(
        (e) => e.toString() == 'TicketStatus.${data['status']}',
        orElse: () => TicketStatus.pending,
      ),
      qrCode: data['qrCode'] ?? '',
      price: (data['price'] ?? 0.0).toDouble(),
      purchaseDate: (data['purchaseDate'] as Timestamp).toDate(),
      checkInDate: data['checkInDate'] != null
          ? (data['checkInDate'] as Timestamp).toDate()
          : null,
      checkInBy: data['checkInBy'],
      paymentId: data['paymentId'],
      metadata: data['metadata'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'eventId': eventId,
      'eventTitle': eventTitle,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'status': status.toString().split('.').last,
      'qrCode': qrCode,
      'price': price,
      'purchaseDate': Timestamp.fromDate(purchaseDate),
      'checkInDate':
          checkInDate != null ? Timestamp.fromDate(checkInDate!) : null,
      'checkInBy': checkInBy,
      'paymentId': paymentId,
      'metadata': metadata,
    };
  }

  TicketModel copyWith({
    String? id,
    String? eventId,
    String? eventTitle,
    String? userId,
    String? userName,
    String? userEmail,
    TicketStatus? status,
    String? qrCode,
    double? price,
    DateTime? purchaseDate,
    DateTime? checkInDate,
    String? checkInBy,
    String? paymentId,
    Map<String, dynamic>? metadata,
  }) {
    return TicketModel(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      eventTitle: eventTitle ?? this.eventTitle,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      status: status ?? this.status,
      qrCode: qrCode ?? this.qrCode,
      price: price ?? this.price,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      checkInDate: checkInDate ?? this.checkInDate,
      checkInBy: checkInBy ?? this.checkInBy,
      paymentId: paymentId ?? this.paymentId,
      metadata: metadata ?? this.metadata,
    );
  }
}
