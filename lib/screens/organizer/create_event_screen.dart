import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/event_model.dart';
import '../../models/category_model.dart';
import '../../services/event_service.dart';
import '../../services/category_service.dart';
import '../../services/storage_service.dart';
import '../../services/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/validators.dart';
import '../shared/loading_widgets.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _venueController = TextEditingController();
  final _maxAttendeesController = TextEditingController();
  final _priceController = TextEditingController();
  
  DateTime? _startDate;
  TimeOfDay? _startTime;
  DateTime? _endDate;
  TimeOfDay? _endTime;
  CategoryModel? _selectedCategory;
  TicketType _ticketType = TicketType.free;
  XFile? _bannerImage;
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _venueController.dispose();
    _maxAttendeesController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final storageService = Provider.of<StorageService>(context, listen: false);
    final image = await storageService.pickImageFromGallery();
    if (image != null) {
      setState(() {
        _bannerImage = image;
      });
    }
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  Future<void> _submitEvent() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
      return;
    }

    if (_startDate == null || _startTime == null || _endDate == null || _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select start and end date/time')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final eventService = Provider.of<EventService>(context, listen: false);
      final storageService = Provider.of<StorageService>(context, listen: false);
      final currentUser = authService.currentUser!;

      // Upload banner image if selected
      String? bannerUrl;
      if (_bannerImage != null) {
        bannerUrl = await storageService.uploadEventBanner(
          _bannerImage!, 
          'temp_${DateTime.now().millisecondsSinceEpoch}'
        );
      }

      // Get organizer profile for name
      final organizerProfile = await authService.getUserProfile(currentUser.uid);
      final organizerName = organizerProfile?.name ?? currentUser.email ?? 'Unknown';

      // Combine date and time
      final startDateTime = DateTime(
        _startDate!.year,
        _startDate!.month,
        _startDate!.day,
        _startTime!.hour,
        _startTime!.minute,
      );

      final endDateTime = DateTime(
        _endDate!.year,
        _endDate!.month,
        _endDate!.day,
        _endTime!.hour,
        _endTime!.minute,
      );

      final event = EventModel(
        id: '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        venue: _venueController.text.trim(),
        startDate: startDateTime,
        endDate: endDateTime,
        categoryId: _selectedCategory!.id,
        categoryName: _selectedCategory!.name,
        organizerId: currentUser.uid,
        organizerName: organizerName,
        bannerUrl: bannerUrl,
        maxAttendees: int.tryParse(_maxAttendeesController.text) ?? 100,
        currentAttendees: 0,
        ticketType: _ticketType,
        ticketPrice: _ticketType == TicketType.paid 
            ? double.tryParse(_priceController.text) ?? 0 
            : 0,
        status: EventStatus.pending,
        tags: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await eventService.createEvent(event);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Event submitted for approval!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryService = Provider.of<CategoryService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Event'),
      ),
      body: _isLoading
          ? const CustomLoadingIndicator(message: 'Creating event...')
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppDimensions.paddingM),
                children: [
                  // Banner Image
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                        image: _bannerImage != null
                            ? DecorationImage(
                                image: NetworkImage(_bannerImage!.path), // Use path for preview
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _bannerImage == null
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate, size: 50, color: Colors.grey),
                                SizedBox(height: AppDimensions.paddingS),
                                Text('Add Event Banner'),
                              ],
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.paddingL),

                  // Title
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Event Title *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value?.trim().isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: AppDimensions.paddingM),

                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description *',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 4,
                    validator: (value) => value?.trim().isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: AppDimensions.paddingM),

                  // Category
                  StreamBuilder<List<CategoryModel>>(
                    stream: categoryService.streamActiveCategories(),
                    builder: (context, snapshot) {
                      final categories = snapshot.data ?? [];
                      
                      // Ensure selected category is in the list or set to null
                      CategoryModel? validatedSelection = _selectedCategory;
                      if (validatedSelection != null && 
                          !categories.any((cat) => cat.id == validatedSelection!.id)) {
                        validatedSelection = null;
                        // Update the state if needed
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (_selectedCategory != null) {
                            setState(() {
                              _selectedCategory = null;
                            });
                          }
                        });
                      }
                      
                      return DropdownButtonFormField<CategoryModel>(
                        value: validatedSelection,
                        decoration: const InputDecoration(
                          labelText: 'Category *',
                          border: OutlineInputBorder(),
                        ),
                        items: categories.map((cat) {
                          return DropdownMenuItem(
                            value: cat,
                            child: Row(
                              children: [
                                const Text('📅'),
                                const SizedBox(width: AppDimensions.paddingS),
                                Text(cat.name),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value;
                          });
                        },
                        validator: (value) => value == null ? 'Required' : null,
                      );
                    },
                  ),
                  const SizedBox(height: AppDimensions.paddingM),

                  // Venue
                  TextFormField(
                    controller: _venueController,
                    decoration: const InputDecoration(
                      labelText: 'Venue *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.location_on),
                    ),
                    validator: (value) => value?.trim().isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: AppDimensions.paddingM),

                  // Start Date & Time
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _selectDate(context, true),
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                            _startDate == null 
                                ? 'Start Date *' 
                                : '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.paddingS),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _selectTime(context, true),
                          icon: const Icon(Icons.access_time),
                          label: Text(
                            _startTime == null 
                                ? 'Start Time *' 
                                : _startTime!.format(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.paddingM),

                  // End Date & Time
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _selectDate(context, false),
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                            _endDate == null 
                                ? 'End Date *' 
                                : '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.paddingS),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _selectTime(context, false),
                          icon: const Icon(Icons.access_time),
                          label: Text(
                            _endTime == null 
                                ? 'End Time *' 
                                : _endTime!.format(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.paddingM),

                  // Max Attendees
                  TextFormField(
                    controller: _maxAttendeesController,
                    decoration: const InputDecoration(
                      labelText: 'Max Attendees',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.people),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: AppDimensions.paddingM),

                  // Ticket Type
                  DropdownButtonFormField<TicketType>(
                    value: _ticketType,
                    decoration: const InputDecoration(
                      labelText: 'Ticket Type',
                      border: OutlineInputBorder(),
                    ),
                    items: TicketType.values.map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(type.name.toUpperCase()),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _ticketType = value!;
                      });
                    },
                  ),
                  const SizedBox(height: AppDimensions.paddingM),

                  // Price (if paid)
                  if (_ticketType == TicketType.paid)
                    TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        labelText: 'Ticket Price *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                      keyboardType: TextInputType.number,
                      validator: Validators.validatePrice,
                    ),
                  const SizedBox(height: AppDimensions.paddingL),

                  // Submit Button
                  ElevatedButton(
                    onPressed: _submitEvent,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(AppDimensions.paddingM),
                    ),
                    child: const Text('Submit for Approval'),
                  ),
                ],
              ),
            ),
    );
  }
}
