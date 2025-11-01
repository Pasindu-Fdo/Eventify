import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../models/gallery_model.dart';
import '../../services/event_service.dart';
import '../../services/auth_service.dart';
import '../../services/storage_service.dart';
import '../../services/gallery_service.dart';
import '../../core/constants/app_constants.dart';
import '../shared/loading_widgets.dart';

class GalleryScreen extends StatefulWidget {
  final String eventId;

  const GalleryScreen({super.key, required this.eventId});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  bool _isUploading = false;

  @override
  Widget build(BuildContext context) {
    final eventService = Provider.of<EventService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Gallery'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Gallery Info'),
                  content: const Text(
                    'Upload and manage photos from your event. '
                    'Photos can be shared with attendees and used for promotional purposes.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<EventModel?>(
        future: eventService.getEventById(widget.eventId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const CustomLoadingIndicator();
          }

          if (snapshot.hasError || snapshot.data == null) {
            return const Center(child: Text('Error loading event'));
          }

          final event = snapshot.data!;

          return Column(
            children: [
              // Event header
              Container(
                padding: const EdgeInsets.all(AppDimensions.paddingM),
                color: AppColors.primary.withOpacity(0.1),
                child: Row(
                  children: [
                    if (event.bannerUrl != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                        child: Image.network(
                          event.bannerUrl!,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 60,
                            height: 60,
                            color: AppColors.textSecondary,
                            child: const Icon(Icons.event, color: Colors.white),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                        ),
                        child: const Icon(Icons.event, color: Colors.white),
                      ),
                    const SizedBox(width: AppDimensions.paddingM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.title,
                            style: AppTextStyles.heading3,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            event.venue,
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Gallery content
              Expanded(
                child: _buildGalleryContent(),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isUploading ? null : () => _uploadImage(context),
        icon: _isUploading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.add_photo_alternate),
        label: Text(_isUploading ? 'Uploading...' : 'Add Photos'),
      ),
    );
  }

  Widget _buildGalleryContent() {
    final galleryService = Provider.of<GalleryService>(context, listen: false);
    
    return StreamBuilder<List<GalleryImage>>(
      stream: galleryService.streamOrganizerEventGallery(widget.eventId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Error loading gallery: ${snapshot.error}'),
          );
        }

        final images = snapshot.data ?? [];

        if (images.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingL),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    size: 100,
                    color: AppColors.textSecondary.withOpacity(0.5),
                  ),
                  const SizedBox(height: AppDimensions.paddingL),
                  Text(
                    'No Photos Yet',
                    style: AppTextStyles.heading3.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppDimensions.paddingM),
                  Text(
                    'Start building your event gallery by uploading photos.',
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.paddingL),
                  ElevatedButton.icon(
                    onPressed: () => _uploadImage(context),
                    icon: const Icon(Icons.add_photo_alternate),
                    label: const Text('Upload First Photo'),
                  ),
                ],
              ),
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(AppDimensions.paddingM),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppDimensions.paddingM,
            mainAxisSpacing: AppDimensions.paddingM,
            childAspectRatio: 1.0,
          ),
          itemCount: images.length,
          itemBuilder: (context, index) {
            final image = images[index];
            return _GalleryImageCard(
              image: image,
              onDelete: () => _deleteImage(image.id),
              onApprove: image.isApproved ? null : () => _approveImage(image.id),
            );
          },
        );
      },
    );
  }

  Future<void> _approveImage(String imageId) async {
    final galleryService = Provider.of<GalleryService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    
    try {
      await galleryService.approveImage(imageId, authService.currentUser!.uid);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image approved!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error approving image: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _deleteImage(String imageId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Image'),
        content: const Text('Are you sure you want to delete this image?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final galleryService = Provider.of<GalleryService>(context, listen: false);
    
    try {
      await galleryService.deleteImage(imageId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image deleted'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting image: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _uploadImage(BuildContext context) async {
    final storageService = Provider.of<StorageService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final galleryService = Provider.of<GalleryService>(context, listen: false);

    try {
      setState(() => _isUploading = true);

      final image = await storageService.pickImageFromGallery();
      if (image == null) {
        setState(() => _isUploading = false);
        return;
      }

      // Upload to Firebase Storage
      final imageUrl = await storageService.uploadGalleryImage(
        image,
        widget.eventId,
      );

      // Get current user
      final currentUser = authService.currentUser;
      if (currentUser == null) {
        throw 'User not logged in';
      }

      // Get user profile for name
      final userProfile = await authService.getUserProfile(currentUser.uid);
      final uploaderName = userProfile?.name ?? currentUser.email ?? 'Unknown';

      // Save to Firestore with gallery model
      final galleryImage = GalleryImage(
        id: '',
        eventId: widget.eventId,
        imageUrl: imageUrl,
        uploadedBy: currentUser.uid,
        uploaderName: uploaderName,
        uploadedAt: DateTime.now(),
        isApproved: true, // Auto-approve for organizers
        approvedBy: currentUser.uid,
        approvedAt: DateTime.now(),
      );

      await galleryService.addGalleryImage(galleryImage);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo uploaded successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading photo: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }
}

class _GalleryImageCard extends StatelessWidget {
  final GalleryImage image;
  final VoidCallback onDelete;
  final VoidCallback? onApprove;

  const _GalleryImageCard({
    required this.image,
    required this.onDelete,
    this.onApprove,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Image
          Image.network(
            image.imageUrl,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return const Center(child: CircularProgressIndicator());
            },
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: Colors.grey[300],
                child: const Icon(Icons.broken_image, size: 50),
              );
            },
          ),
          
          // Overlay with actions
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(AppDimensions.radiusM),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onApprove != null)
                    IconButton(
                      icon: const Icon(Icons.check, color: Colors.white, size: 20),
                      onPressed: onApprove,
                      tooltip: 'Approve',
                    ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.white, size: 20),
                    onPressed: onDelete,
                    tooltip: 'Delete',
                  ),
                ],
              ),
            ),
          ),
          
          // Approval status badge
          if (!image.isApproved)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 4,
                  horizontal: 8,
                ),
                color: AppColors.warning.withOpacity(0.9),
                child: const Text(
                  'Pending Approval',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
