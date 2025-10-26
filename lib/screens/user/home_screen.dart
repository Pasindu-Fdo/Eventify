import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/event_service.dart';
import '../../services/category_service.dart';
import '../../models/event_model.dart';
import '../../models/category_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/routes/app_router.dart';
import '../shared/event_card.dart';
import '../shared/category_filter.dart';
import '../shared/loading_widgets.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  String? _selectedCategoryId;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final eventService = context.read<EventService>();
    final categoryService = context.read<CategoryService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Eventify'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.of(context).pushNamed(AppRouter.userNotifications);
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              Navigator.of(context).pushNamed(AppRouter.userProfile);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search events...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),

          // Category Filter
          StreamBuilder<List<CategoryModel>>(
            stream: categoryService.streamActiveCategories(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const SizedBox(height: 50);
              }

              return CategoryFilterChips(
                categories: snapshot.data!,
                selectedCategoryId: _selectedCategoryId,
                onCategorySelected: (categoryId) {
                  setState(() {
                    _selectedCategoryId = categoryId;
                  });
                },
              );
            },
          ),

          const SizedBox(height: AppDimensions.paddingS),

          // Events List
          Expanded(
            child: StreamBuilder<List<EventModel>>(
              stream: _selectedCategoryId == null
                  ? eventService.streamApprovedEvents()
                  : eventService.streamEventsByCategory(_selectedCategoryId!),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorStateWidget(
                    message: snapshot.error.toString(),
                    onRetry: () {
                      setState(() {});
                    },
                  );
                }

                if (!snapshot.hasData) {
                  return const CustomLoadingIndicator(
                    message: 'Loading events...',
                  );
                }

                var events = snapshot.data!;

                // Apply search filter
                if (_searchQuery.isNotEmpty) {
                  events = events.where((event) {
                    final query = _searchQuery.toLowerCase();
                    return event.title.toLowerCase().contains(query) ||
                        event.description.toLowerCase().contains(query) ||
                        event.categoryName.toLowerCase().contains(query) ||
                        event.tags.any((tag) => tag.toLowerCase().contains(query));
                  }).toList();
                }

                // Filter upcoming events
                events = events.where((event) => 
                  event.isUpcoming || event.isOngoing
                ).toList();

                if (events.isEmpty) {
                  return EmptyStateWidget(
                    icon: Icons.event_busy,
                    title: 'No Events Found',
                    message: _searchQuery.isNotEmpty
                        ? 'No events match your search.'
                        : 'No upcoming events available at the moment.',
                    action: _searchQuery.isNotEmpty
                        ? ElevatedButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                            child: const Text('Clear Search'),
                          )
                        : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    setState(() {});
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.only(
                      bottom: AppDimensions.paddingXL,
                    ),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      return EventCard(
                        event: event,
                        onTap: () {
                          Navigator.of(context).pushNamed(
                            AppRouter.userEventDetails,
                            arguments: event.id,
                          );
                        },
                        trailing: event.isFull
                            ? Chip(
                                label: Text(
                                  'FULL',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                backgroundColor: AppColors.error.withOpacity(0.1),
                              )
                            : null,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.confirmation_num),
            label: 'My Tickets',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: 'Notifications',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
        onTap: (index) {
          switch (index) {
            case 0:
              // Already on home
              break;
            case 1:
              Navigator.of(context).pushNamed(AppRouter.userMyTickets);
              break;
            case 2:
              Navigator.of(context).pushNamed(AppRouter.userNotifications);
              break;
            case 3:
              Navigator.of(context).pushNamed(AppRouter.userProfile);
              break;
          }
        },
      ),
    );
  }
}
