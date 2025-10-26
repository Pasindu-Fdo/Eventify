import 'package:cloud_firestore/cloud_firestore.dart';

class GalleryImage {
  final String id;
  final String eventId;
  final String imageUrl;
  final String? thumbnailUrl;
  final String uploadedBy;
  final String uploaderName;
  final DateTime uploadedAt;
  final String? caption;
  final List<String> tags;
  final bool isApproved;
  final String? approvedBy;
  final DateTime? approvedAt;
  final Map<String, dynamic>? metadata;

  GalleryImage({
    required this.id,
    required this.eventId,
    required this.imageUrl,
    this.thumbnailUrl,
    required this.uploadedBy,
    required this.uploaderName,
    required this.uploadedAt,
    this.caption,
    this.tags = const [],
    this.isApproved = false,
    this.approvedBy,
    this.approvedAt,
    this.metadata,
  });

  factory GalleryImage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GalleryImage(
      id: doc.id,
      eventId: data['eventId'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      thumbnailUrl: data['thumbnailUrl'],
      uploadedBy: data['uploadedBy'] ?? '',
      uploaderName: data['uploaderName'] ?? '',
      uploadedAt: (data['uploadedAt'] as Timestamp).toDate(),
      caption: data['caption'],
      tags: List<String>.from(data['tags'] ?? []),
      isApproved: data['isApproved'] ?? false,
      approvedBy: data['approvedBy'],
      approvedAt: data['approvedAt'] != null
          ? (data['approvedAt'] as Timestamp).toDate()
          : null,
      metadata: data['metadata'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'eventId': eventId,
      'imageUrl': imageUrl,
      'thumbnailUrl': thumbnailUrl,
      'uploadedBy': uploadedBy,
      'uploaderName': uploaderName,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'caption': caption,
      'tags': tags,
      'isApproved': isApproved,
      'approvedBy': approvedBy,
      'approvedAt':
          approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'metadata': metadata,
    };
  }

  GalleryImage copyWith({
    String? id,
    String? eventId,
    String? imageUrl,
    String? thumbnailUrl,
    String? uploadedBy,
    String? uploaderName,
    DateTime? uploadedAt,
    String? caption,
    List<String>? tags,
    bool? isApproved,
    String? approvedBy,
    DateTime? approvedAt,
    Map<String, dynamic>? metadata,
  }) {
    return GalleryImage(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      imageUrl: imageUrl ?? this.imageUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      uploadedBy: uploadedBy ?? this.uploadedBy,
      uploaderName: uploaderName ?? this.uploaderName,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      caption: caption ?? this.caption,
      tags: tags ?? this.tags,
      isApproved: isApproved ?? this.isApproved,
      approvedBy: approvedBy ?? this.approvedBy,
      approvedAt: approvedAt ?? this.approvedAt,
      metadata: metadata ?? this.metadata,
    );
  }
}
