import 'package:flutter/material.dart';
import '../../models/user_model.dart';

class AppRouter {
  // Route names
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  
  // Admin routes
  static const String adminDashboard = '/admin/dashboard';
  static const String adminEvents = '/admin/events';
  static const String adminUsers = '/admin/users';
  static const String adminCategories = '/admin/categories';
  static const String adminReports = '/admin/reports';
  
  // Organizer routes
  static const String organizerDashboard = '/organizer/dashboard';
  static const String organizerCreateEvent = '/organizer/create-event';
  static const String organizerMyEvents = '/organizer/my-events';
  static const String organizerEventDetails = '/organizer/event-details';
  static const String organizerCommittee = '/organizer/committee';
  static const String organizerAttendees = '/organizer/attendees';
  static const String organizerGallery = '/organizer/gallery';
  
  // Committee routes
  static const String committeeDashboard = '/committee/dashboard';
  static const String committeeEvents = '/committee/events';
  static const String committeeEventDetails = '/committee/event-details';
  
  // User routes
  static const String userHome = '/user/home';
  static const String userEventDetails = '/user/event-details';
  static const String userMyTickets = '/user/my-tickets';
  static const String userNotifications = '/user/notifications';
  static const String userProfile = '/user/profile';
  
  // Shared routes
  static const String eventDetails = '/event-details';
  static const String profile = '/profile';
  static const String settings = '/settings';

  // Get initial route based on user role
  static String getInitialRoute(UserRole? role) {
    if (role == null) return login;
    
    switch (role) {
      case UserRole.admin:
        return adminDashboard;
      case UserRole.organizer:
        return organizerDashboard;
      case UserRole.committee:
        return committeeDashboard;
      case UserRole.user:
        return userHome;
    }
  }

  // Check if user has access to route
  static bool hasAccess(String route, UserRole role) {
    if (route.startsWith('/admin/')) {
      return role == UserRole.admin;
    } else if (route.startsWith('/organizer/')) {
      return role == UserRole.organizer || role == UserRole.admin;
    } else if (route.startsWith('/committee/')) {
      return role == UserRole.committee || role == UserRole.organizer || role == UserRole.admin;
    } else if (route.startsWith('/user/')) {
      return true; // All authenticated users can access user routes
    }
    return true;
  }

  // Navigate to role-specific dashboard
  static void navigateToDashboard(BuildContext context, UserRole role) {
    final route = getInitialRoute(role);
    Navigator.of(context).pushNamedAndRemoveUntil(route, (route) => false);
  }

  // Navigate to event details (role-aware)
  static void navigateToEventDetails(
    BuildContext context,
    String eventId,
    UserRole role,
  ) {
    String route;
    switch (role) {
      case UserRole.admin:
      case UserRole.organizer:
        route = organizerEventDetails;
        break;
      case UserRole.committee:
        route = committeeEventDetails;
        break;
      case UserRole.user:
        route = userEventDetails;
        break;
    }
    
    Navigator.of(context).pushNamed(route, arguments: eventId);
  }
}
