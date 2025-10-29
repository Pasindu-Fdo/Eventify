import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/committee_model.dart';
import '../../models/event_model.dart';
import '../../services/committee_service.dart';
import '../../services/event_service.dart';
import '../../services/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/datetime_helper.dart';
import '../shared/loading_widgets.dart';

class CommitteeScreen extends StatefulWidget {
  final String? eventId; // Optional: if null, shows all events' committee members

  const CommitteeScreen({super.key, this.eventId});

  @override
  State<CommitteeScreen> createState() => _CommitteeScreenState();
}

class _CommitteeScreenState extends State<CommitteeScreen> {
  String _searchQuery = '';
  CommitteeRole? _filterRole;

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final committeeService = Provider.of<CommitteeService>(context, listen: false);
    final eventService = Provider.of<EventService>(context, listen: false);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please login')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.eventId != null ? 'Event Committee' : 'All Committee Members'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      floatingActionButton: widget.eventId != null
          ? FloatingActionButton.extended(
              onPressed: () async {
                // Get event details first
                final event = await eventService.getEventById(widget.eventId!);
                if (event != null && mounted) {
                  Navigator.pushNamed(
                    context,
                    '/organizer/add-committee-member',
                    arguments: {
                      'eventId': widget.eventId!,
                      'eventTitle': event.title,
                    },
                  );
                }
              },
              icon: const Icon(Icons.person_add),
              label: const Text('Add Member'),
            )
          : null,
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by name or email...',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),

          // Filter chip
          if (_filterRole != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingM),
              child: Chip(
                label: Text('Role: ${_getRoleName(_filterRole!)}'),
                onDeleted: () {
                  setState(() {
                    _filterRole = null;
                  });
                },
              ),
            ),

          // Committee list
          Expanded(
            child: widget.eventId != null
                ? _buildEventCommittee(committeeService, widget.eventId!)
                : _buildAllCommittee(eventService, committeeService, currentUser.uid),
          ),
        ],
      ),
    );
  }

  Widget _buildEventCommittee(CommitteeService committeeService, String eventId) {
    return StreamBuilder<List<CommitteeMember>>(
      stream: committeeService.streamEventCommittee(eventId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const CustomLoadingIndicator();
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        var members = snapshot.data ?? [];
        members = _applyFilters(members);

        if (members.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.group_outlined, size: 64, color: AppColors.textSecondary),
                SizedBox(height: AppDimensions.paddingM),
                Text('No committee members found', style: AppTextStyles.bodyLarge),
              ],
            ),
          );
        }

        return _buildCommitteeList(members, committeeService);
      },
    );
  }

  Widget _buildAllCommittee(EventService eventService, CommitteeService committeeService, String organizerId) {
    return StreamBuilder<List<EventModel>>(
      stream: eventService.streamEventsByOrganizer(organizerId),
      builder: (context, eventsSnapshot) {
        if (eventsSnapshot.connectionState == ConnectionState.waiting) {
          return const CustomLoadingIndicator();
        }

        final events = eventsSnapshot.data ?? [];
        if (events.isEmpty) {
          return const Center(child: Text('No events found'));
        }

        // Combine committee members from all events
        return StreamBuilder<List<List<CommitteeMember>>>(
          stream: Stream.value(events).asyncMap((events) async {
            final allMembers = <List<CommitteeMember>>[];
            for (var event in events) {
              final members = await committeeService.streamEventCommittee(event.id).first;
              allMembers.add(members);
            }
            return allMembers;
          }),
          builder: (context, membersSnapshot) {
            if (membersSnapshot.connectionState == ConnectionState.waiting) {
              return const CustomLoadingIndicator();
            }

            var allMembers = membersSnapshot.data?.expand((list) => list).toList() ?? [];
            allMembers = _applyFilters(allMembers);

            if (allMembers.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.group_outlined, size: 64, color: AppColors.textSecondary),
                    SizedBox(height: AppDimensions.paddingM),
                    Text('No committee members found', style: AppTextStyles.bodyLarge),
                  ],
                ),
              );
            }

            return _buildCommitteeList(allMembers, committeeService);
          },
        );
      },
    );
  }

  List<CommitteeMember> _applyFilters(List<CommitteeMember> members) {
    var filtered = members;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((member) {
        return member.userName.toLowerCase().contains(_searchQuery) ||
               member.userEmail.toLowerCase().contains(_searchQuery);
      }).toList();
    }

    // Apply role filter
    if (_filterRole != null) {
      filtered = filtered.where((member) => member.role == _filterRole).toList();
    }

    return filtered;
  }

  Widget _buildCommitteeList(List<CommitteeMember> members, CommitteeService committeeService) {
    // Group by role
    final groupedByRole = <CommitteeRole, List<CommitteeMember>>{};
    for (var member in members) {
      groupedByRole.putIfAbsent(member.role, () => []).add(member);
    }

    return ListView.builder(
      itemCount: members.length,
      itemBuilder: (context, index) {
        final member = members[index];
        return _CommitteeCard(member: member, committeeService: committeeService);
      },
    );
  }

  String _getRoleName(CommitteeRole role) {
    switch (role) {
      case CommitteeRole.coOrganizer:
        return 'Co-Organizer';
      case CommitteeRole.media:
        return 'Media';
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

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Role'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('All'),
              leading: Radio<CommitteeRole?>(
                value: null,
                groupValue: _filterRole,
                onChanged: (value) {
                  setState(() => _filterRole = value);
                  Navigator.pop(context);
                },
              ),
            ),
            ...CommitteeRole.values.map((role) {
              return ListTile(
                title: Text(_getRoleName(role)),
                leading: Radio<CommitteeRole?>(
                  value: role,
                  groupValue: _filterRole,
                  onChanged: (value) {
                    setState(() => _filterRole = value);
                    Navigator.pop(context);
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showAddMemberDialog(BuildContext context, CommitteeService committeeService, String eventId) {
    // This would show a dialog to add a new committee member
    // Implementation simplified for now
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Add committee member feature coming soon')),
    );
  }
}

class _CommitteeCard extends StatelessWidget {
  final CommitteeMember member;
  final CommitteeService committeeService;

  const _CommitteeCard({required this.member, required this.committeeService});

  @override
  Widget build(BuildContext context) {
    final roleColor = _getRoleColor(member.role);
    final roleIcon = _getRoleIcon(member.role);

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingM,
        vertical: AppDimensions.paddingS,
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: roleColor.withOpacity(0.2),
          backgroundImage: member.userPhotoUrl != null ? NetworkImage(member.userPhotoUrl!) : null,
          child: member.userPhotoUrl == null ? Icon(roleIcon, color: roleColor) : null,
        ),
        title: Text(member.userName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(member.userEmail),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: roleColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _getRoleName(member.role).toUpperCase(),
                style: AppTextStyles.bodySmall.copyWith(
                  color: roleColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Assigned: ${DateTimeHelper.formatDate(member.assignedAt)}',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit),
                  SizedBox(width: 8),
                  Text('Edit Role'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'remove',
              child: Row(
                children: [
                  Icon(Icons.delete, color: AppColors.error),
                  SizedBox(width: 8),
                  Text('Remove'),
                ],
              ),
            ),
          ],
          onSelected: (value) => _handleAction(context, value.toString(), member),
        ),
      ),
    );
  }

  String _getRoleName(CommitteeRole role) {
    switch (role) {
      case CommitteeRole.coOrganizer:
        return 'Co-Organizer';
      case CommitteeRole.media:
        return 'Media';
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

  Color _getRoleColor(CommitteeRole role) {
    switch (role) {
      case CommitteeRole.coOrganizer:
        return AppColors.primary;
      case CommitteeRole.media:
        return AppColors.info;
      case CommitteeRole.finance:
        return AppColors.success;
      case CommitteeRole.registration:
        return AppColors.warning;
      case CommitteeRole.marketing:
        return AppColors.secondary;
      case CommitteeRole.logistics:
        return AppColors.accent;
    }
  }

  IconData _getRoleIcon(CommitteeRole role) {
    switch (role) {
      case CommitteeRole.coOrganizer:
        return Icons.person_outline;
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

  void _handleAction(BuildContext context, String action, CommitteeMember member) {
    switch (action) {
      case 'edit':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Edit feature coming soon')),
        );
        break;
      case 'remove':
        _removeMember(context, member);
        break;
    }
  }

  void _removeMember(BuildContext context, CommitteeMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Committee Member'),
        content: Text('Are you sure you want to remove ${member.userName} from the committee?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await committeeService.removeCommitteeMember(member.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Committee member removed successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }
}
