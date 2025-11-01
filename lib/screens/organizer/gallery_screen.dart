import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../services/auth_service.dart';
import '../../services/storage_service.dart';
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
    // Placeholder for gallery - would integrate with Firebase Storage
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

  Future<void> _uploadImage(BuildContext context) async {
    final storageService = Provider.of<StorageService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);

    try {
      setState(() => _isUploading = true);

      final image = await storageService.pickImageFromGallery();
      if (image == null) {
        setState(() => _isUploading = false);
        return;
      }

      // Upload to Firebase Storage
      // ignore: unused_local_variable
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
      // ignore: unused_local_variable
      final uploaderName = userProfile?.name ?? currentUser.email ?? 'Unknown';

      // TODO: Save to Firestore with gallery model
      // This will be used to display gallery and manage approvals
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo uploaded successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
        
        // Refresh gallery view
        setState(() {});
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
