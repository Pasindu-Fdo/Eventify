import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  admin,
  user,
  organizer,
  committee,
}

enum UserApprovalStatus {
  pending,
  approved,
  rejected,
}

extension UserRoleExtension on UserRole {
  String get name {
    switch (this) {
      case UserRole.admin:
        return 'admin';
      case UserRole.user:
        return 'user';
      case UserRole.organizer:
        return 'organizer';
      case UserRole.committee:
        return 'committee';
    }
  }
}

class UserModel {
  final String uid;
  final String email;
  final String name;
  final String phone;
  final String? profilePhotoUrl;
  final UserRole role;
  final UserApprovalStatus approvalStatus;
  final bool isActive;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.phone,
    this.profilePhotoUrl,
    required this.role,
    this.approvalStatus = UserApprovalStatus.pending,
    this.isActive = true,
    required this.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      profilePhotoUrl: data['profilePhotoUrl'],
      role: UserRole.values.firstWhere(
        (e) => e.toString() == 'UserRole.${data['role']}',
        orElse: () => UserRole.user,
      ),
      approvalStatus: UserApprovalStatus.values.firstWhere(
        (e) => e.toString() == 'UserApprovalStatus.${data['approvalStatus']}',
        orElse: () => UserApprovalStatus.pending,
      ),
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'name': name,
      'phone': phone,
      'profilePhotoUrl': profilePhotoUrl,
      'role': role.toString().split('.').last,
      'approvalStatus': approvalStatus.toString().split('.').last,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? phone,
    String? profilePhotoUrl,
    UserRole? role,
    UserApprovalStatus? approvalStatus,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      role: role ?? this.role,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}