import 'package:cloud_firestore/cloud_firestore.dart';

enum CommitteeRole {
  coOrganizer,
  media,
  finance,
  registration,
  marketing,
  logistics,
}

class CommitteeMember {
  final String id;
  final String eventId;
  final String userId;
  final String userName;
  final String userEmail;
  final String? userPhotoUrl;
  final CommitteeRole role;
  final List<String> permissions;
  final DateTime assignedAt;
  final String assignedBy;
  final bool isActive;
  final Map<String, dynamic>? metadata;

  CommitteeMember({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.userName,
    required this.userEmail,
    this.userPhotoUrl,
    required this.role,
    this.permissions = const [],
    required this.assignedAt,
    required this.assignedBy,
    this.isActive = true,
    this.metadata,
  });

  factory CommitteeMember.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CommitteeMember(
      id: doc.id,
      eventId: data['eventId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      userEmail: data['userEmail'] ?? '',
      userPhotoUrl: data['userPhotoUrl'],
      role: CommitteeRole.values.firstWhere(
        (e) => e.toString() == 'CommitteeRole.${data['role']}',
        orElse: () => CommitteeRole.registration,
      ),
      permissions: List<String>.from(data['permissions'] ?? []),
      assignedAt: (data['assignedAt'] as Timestamp).toDate(),
      assignedBy: data['assignedBy'] ?? '',
      isActive: data['isActive'] ?? true,
      metadata: data['metadata'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'eventId': eventId,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'userPhotoUrl': userPhotoUrl,
      'role': role.toString().split('.').last,
      'permissions': permissions,
      'assignedAt': Timestamp.fromDate(assignedAt),
      'assignedBy': assignedBy,
      'isActive': isActive,
      'metadata': metadata,
    };
  }

  CommitteeMember copyWith({
    String? id,
    String? eventId,
    String? userId,
    String? userName,
    String? userEmail,
    String? userPhotoUrl,
    CommitteeRole? role,
    List<String>? permissions,
    DateTime? assignedAt,
    String? assignedBy,
    bool? isActive,
    Map<String, dynamic>? metadata,
  }) {
    return CommitteeMember(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userPhotoUrl: userPhotoUrl ?? this.userPhotoUrl,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      assignedAt: assignedAt ?? this.assignedAt,
      assignedBy: assignedBy ?? this.assignedBy,
      isActive: isActive ?? this.isActive,
      metadata: metadata ?? this.metadata,
    );
  }

  String get roleDisplayName {
    switch (role) {
      case CommitteeRole.coOrganizer:
        return 'Co-Organizer';
      case CommitteeRole.media:
        return 'Media & Photography';
      case CommitteeRole.finance:
        return 'Finance';
      case CommitteeRole.registration:
        return 'Registration';
      case CommitteeRole.marketing:
        return 'Marketing';
      case CommitteeRole.logistics:
        return 'Logistics';
    }
  }
}
