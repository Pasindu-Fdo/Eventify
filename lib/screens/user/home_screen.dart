import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/event_service.dart';
import '../../services/category_service.dart';
import '../../services/committee_service.dart';
import '../../services/auth_service.dart';
import '../../models/event_model.dart';
import '../../models/category_model.dart';
import '../../models/committee_model.dart';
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

  // Filter committee assignments to only show active (non-completed) events
  Future<List<CommitteeMember>> _filterActiveAssignments(
    List<CommitteeMember> assignments,
    EventService eventService,
  ) async {
    final activeAssignments = <CommitteeMember>[];
    
    for (var assignment in assignments) {
      final event = await eventService.getEventById(assignment.eventId);
      // Only include if event exists and is not completed
      if (event != null && event.status != EventStatus.completed) {
        activeAssignments.add(assignment);
      }
    }
    
    return activeAssignments;
  }

  @override
  Widget build(BuildContext context) {
    final eventService = context.read<EventService>();
    final categoryService = context.read<CategoryService>();
    final committeeService = context.read<CommitteeService>();
    final authService = context.read<AuthService>();
    final currentUser = authService.currentUser;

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
          // Committee Assignments Section (if any)
          if (currentUser != null)
            StreamBuilder<List<CommitteeMember>>(
              stream: committeeService.streamUserCommitteeAssignments(currentUser.uid),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const SizedBox.shrink();
                }

                // Filter out assignments for completed events
                final allAssignments = snapshot.data!;
                
                return FutureBuilder<List<CommitteeMember>>(
                  future: _filterActiveAssignments(allAssignments, eventService),
                  builder: (context, filteredSnapshot) {
                    if (!filteredSnapshot.hasData || filteredSnapshot.data!.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    
                    final assignments = filteredSnapshot.data!;
                
                return Container(
                  margin: const EdgeInsets.fromLTRB(
                    AppDimensions.paddingM,
                    AppDimensions.paddingM,
                    AppDimensions.paddingM,
                    0,
                  ),
                  padding: const EdgeInsets.all(AppDimensions.paddingM),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withOpacity(0.1),
                        AppColors.accent.withOpacity(0.1),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    border: Border.all(
                      color: AppColors.primary.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.badge,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: AppDimensions.paddingS),
                          Text(
                            'Committee Assignments',
                            style: AppTextStyles.bodyLarge.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.paddingS,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                            ),
                            child: Text(
                              '${assignments.length}',
                              style: AppTextStyles.caption.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.paddingS),
                      Text(
                        'You have ${assignments.length} active committee ${assignments.length == 1 ? 'role' : 'roles'}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.paddingM),
                      SizedBox(
                        height: 100,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: assignments.length,
                          separatorBuilder: (context, index) => 
                            const SizedBox(width: AppDimensions.paddingS),
                          itemBuilder: (context, index) {
                            final assignment = assignments[index];
                            return _CommitteeAssignmentChip(assignment: assignment);
                          },
                        ),
                      ),
                    ],
                  ),
                );
                  },
                );
              },
            ),
          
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

class _CommitteeAssignmentChip extends StatelessWidget {
  final CommitteeMember assignment;

  const _CommitteeAssignmentChip({required this.assignment});

  Color _getRoleColor() {
    switch (assignment.role) {
      case CommitteeRole.coOrganizer:
        return AppColors.primary;
      case CommitteeRole.media:
        return AppColors.accent;
      case CommitteeRole.finance:
        return AppColors.success;
      case CommitteeRole.registration:
        return AppColors.info;
      case CommitteeRole.marketing:
        return AppColors.warning;
      case CommitteeRole.logistics:
        return Colors.purple;
    }
  }

  IconData _getRoleIcon() {
    switch (assignment.role) {
      case CommitteeRole.coOrganizer:
        return Icons.manage_accounts;
      case CommitteeRole.media:
        return Icons.camera_alt;
      case CommitteeRole.finance:
        return Icons.attach_money;
      case CommitteeRole.registration:
        return Icons.how_to_reg;
      case CommitteeRole.marketing:
        return Icons.campaign;
      case CommitteeRole.logistics:
        return Icons.local_shipping;
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventService = Provider.of<EventService>(context, listen: false);
    
    return FutureBuilder<EventModel?>(
      future: eventService.getEventById(assignment.eventId),
      builder: (context, snapshot) {
        final event = snapshot.data;
        
        return InkWell(
          onTap: () {
            Navigator.pushNamed(
              context,
              AppRouter.committeeEventDetails,
              arguments: assignment.eventId,
            );
          },
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          child: Container(
            width: 160,
            padding: const EdgeInsets.all(AppDimensions.paddingS),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              border: Border.all(
                color: _getRoleColor().withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _getRoleColor().withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                      ),
                      child: Icon(
                        _getRoleIcon(),
                        size: 16,
                        color: _getRoleColor(),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.paddingS),
                    Expanded(
                      child: Text(
                        assignment.role.name.toUpperCase(),
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          color: _getRoleColor(),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Text(
                  event?.title ?? 'Loading...',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
