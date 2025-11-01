import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/committee_model.dart';
import '../../models/user_model.dart';
import '../../services/committee_service.dart';
import '../../services/auth_service.dart';
import '../../core/constants/app_constants.dart';

class AddCommitteeMemberScreen extends StatefulWidget {
  final String eventId;
  final String eventTitle;

  const AddCommitteeMemberScreen({
    super.key,
    required this.eventId,
    required this.eventTitle,
  });

  @override
  State<AddCommitteeMemberScreen> createState() => _AddCommitteeMemberScreenState();
}

class _AddCommitteeMemberScreenState extends State<AddCommitteeMemberScreen> {
  final _searchController = TextEditingController();
  CommitteeRole _selectedRole = CommitteeRole.registration;
  List<String> _selectedPermissions = [];
  UserModel? _selectedUser;
  bool _isSearching = false;
  bool _isAdding = false;
  List<UserModel> _searchResults = [];

  final Map<String, String> _permissionOptions = {
    'view': 'View Event Details',
    'edit': 'Edit Event Details',
    'view_attendees': 'View Attendees',
    'checkin': 'Check-in Attendees',
    'manage_committee': 'Manage Committee',
  };

  @override
  void initState() {
    super.initState();
    // Initialize with default permissions for the default role
    _selectedPermissions = _getDefaultPermissions(_selectedRole);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Get default permissions based on role
  List<String> _getDefaultPermissions(CommitteeRole role) {
    switch (role) {
      case CommitteeRole.coOrganizer:
        return ['view', 'edit', 'view_attendees', 'checkin', 'manage_committee'];
      case CommitteeRole.registration:
        return ['view', 'view_attendees', 'checkin'];
      case CommitteeRole.media:
        return ['view', 'view_attendees'];
      case CommitteeRole.finance:
        return ['view', 'view_attendees', 'edit'];
      case CommitteeRole.marketing:
        return ['view', 'edit'];
      case CommitteeRole.logistics:
        return ['view', 'view_attendees', 'checkin'];
    }
  }

  Future<void> _searchUsers(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);

    try {
      final authService = context.read<AuthService>();
      
      // Search users by email or name
      final users = await authService.searchUsers(query);
      
      // Filter out organizers and admins (only regular users can be committee members)
      final regularUsers = users.where((u) => u.role == UserRole.user).toList();

      setState(() {
        _searchResults = regularUsers;
        _isSearching = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isSearching = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to search users: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _addCommitteeMember() async {
    if (_selectedUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a user'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _isAdding = true);

    try {
      final authService = context.read<AuthService>();
      final committeeService = context.read<CommitteeService>();
      final currentUser = authService.currentUser!;

      // Check if user is already a committee member
      final existing = await committeeService.getCommitteeMember(
        _selectedUser!.uid,
        widget.eventId,
      );

      if (existing != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('User is already a committee member'),
              backgroundColor: AppColors.warning,
            ),
          );
        }
        setState(() => _isAdding = false);
        return;
      }

      // Create committee member
      final member = CommitteeMember(
        id: '',
        eventId: widget.eventId,
        userId: _selectedUser!.uid,
        userName: _selectedUser!.name,
        userEmail: _selectedUser!.email,
        userPhotoUrl: _selectedUser!.profilePhotoUrl,
        role: _selectedRole,
        permissions: _selectedPermissions,
        assignedAt: DateTime.now(),
        assignedBy: currentUser.uid,
        isActive: true,
      );

      await committeeService.addCommitteeMember(member);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Committee member added successfully'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add committee member: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAdding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Committee Member'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.paddingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event info
            Card(
              color: AppColors.primary.withOpacity(0.1),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.paddingM),
                child: Row(
                  children: [
                    const Icon(Icons.event, color: AppColors.primary),
                    const SizedBox(width: AppDimensions.paddingM),
                    Expanded(
                      child: Text(
                        widget.eventTitle,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppDimensions.paddingL),

            // User search
            Text('Search User', style: AppTextStyles.heading3),
            const SizedBox(height: AppDimensions.paddingS),
            Text(
              'Search for a user by email or name to add as committee member',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.paddingM),

            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Enter email or name...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchResults = [];
                                _selectedUser = null;
                              });
                            },
                          )
                        : null,
              ),
              onChanged: (value) {
                _searchUsers(value);
              },
            ),

            const SizedBox(height: AppDimensions.paddingM),

            // Search results
            if (_searchResults.isNotEmpty) ...[
              Text('Search Results', style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              )),
              const SizedBox(height: AppDimensions.paddingS),
              ...(_searchResults.map((user) => Card(
                    color: _selectedUser?.uid == user.uid
                        ? AppColors.primary.withOpacity(0.1)
                        : null,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundImage: user.profilePhotoUrl != null
                            ? NetworkImage(user.profilePhotoUrl!)
                            : null,
                        child: user.profilePhotoUrl == null
                            ? Text(user.name[0].toUpperCase())
                            : null,
                      ),
                      title: Text(user.name),
                      subtitle: Text(user.email),
                      trailing: _selectedUser?.uid == user.uid
                          ? const Icon(Icons.check_circle, color: AppColors.primary)
                          : null,
                      onTap: () {
                        setState(() {
                          _selectedUser = user;
                        });
                      },
                    ),
                  ))),
              const SizedBox(height: AppDimensions.paddingL),
            ],

            if (_searchController.text.isNotEmpty && _searchResults.isEmpty && !_isSearching) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppDimensions.paddingL),
                  child: Text(
                    'No approved users found. Users must be approved by admin and have a regular user role to be added as committee members.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.paddingL),
            ],

            // Selected user
            if (_selectedUser != null) ...[
              const Divider(),
              const SizedBox(height: AppDimensions.paddingL),

              Text('Selected User', style: AppTextStyles.heading3),
              const SizedBox(height: AppDimensions.paddingM),
              Card(
                color: AppColors.success.withOpacity(0.1),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: _selectedUser!.profilePhotoUrl != null
                        ? NetworkImage(_selectedUser!.profilePhotoUrl!)
                        : null,
                    child: _selectedUser!.profilePhotoUrl == null
                        ? Text(_selectedUser!.name[0].toUpperCase())
                        : null,
                  ),
                  title: Text(_selectedUser!.name),
                  subtitle: Text(_selectedUser!.email),
                ),
              ),

              const SizedBox(height: AppDimensions.paddingL),

              // Role selection
              Text('Committee Role', style: AppTextStyles.heading3),
              const SizedBox(height: AppDimensions.paddingM),
              DropdownButtonFormField<CommitteeRole>(
                value: _selectedRole,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                ),
                items: CommitteeRole.values.map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Text(_getRoleName(role)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedRole = value;
                      // Auto-set permissions based on role
                      _selectedPermissions = _getDefaultPermissions(value);
                    });
                  }
                },
              ),

              const SizedBox(height: AppDimensions.paddingL),

              // Permissions
              Text('Permissions', style: AppTextStyles.heading3),
              const SizedBox(height: AppDimensions.paddingS),
              Text(
                'Select what this committee member can do',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.paddingM),

              ...(_permissionOptions.entries.map((entry) => CheckboxListTile(
                    title: Text(entry.value),
                    value: _selectedPermissions.contains(entry.key),
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _selectedPermissions.add(entry.key);
                        } else {
                          _selectedPermissions.remove(entry.key);
                        }
                      });
                    },
                  ))),

              const SizedBox(height: AppDimensions.paddingXL),

              // Add button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isAdding ? null : _addCommitteeMember,
                  child: _isAdding
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Add Committee Member'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getRoleName(CommitteeRole role) {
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
