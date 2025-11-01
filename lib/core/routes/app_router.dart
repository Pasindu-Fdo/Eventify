import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../screens/auth/auth_wrapper.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/admin/dashboard_screen.dart';
import '../../screens/admin/event_management_screen.dart';
import '../../screens/admin/user_management_screen.dart';
import '../../screens/admin/category_management_screen.dart';
import '../../screens/admin/reports_screen.dart';
import '../../screens/admin/user_approval_screen.dart';
import '../../screens/organizer/dashboard_screen.dart';
import '../../screens/organizer/create_event_screen.dart';
import '../../screens/organizer/my_events_screen.dart';
import '../../screens/organizer/event_details_screen.dart';
import '../../screens/organizer/attendees_screen.dart';
import '../../screens/organizer/committee_screen.dart';
import '../../screens/organizer/gallery_screen.dart';
import '../../screens/organizer/qr_scanner_screen.dart';
import '../../screens/organizer/add_committee_member_screen.dart';
import '../../screens/committee/dashboard_screen.dart';
import '../../screens/committee/event_details_screen.dart';
import '../../screens/user/home_screen.dart';
import '../../screens/user/event_details_screen.dart';
import '../../screens/user/gallery_screen.dart';
import '../../screens/user/my_tickets_screen.dart';
import '../../screens/user/notifications_screen.dart';
import '../../screens/user/profile_screen.dart';
import '../../screens/user/edit_profile_screen.dart';

class AppRouter {
  // Route names
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  
  // Admin routes
  static const String adminDashboard = '/admin/dashboard';
  static const String adminEvents = '/admin/events';
  static const String adminEventDetails = '/admin/event-details';
  static const String adminUsers = '/admin/users';
  static const String adminCategories = '/admin/categories';
  static const String adminReports = '/admin/reports';
  static const String adminUserApprovals = '/admin/user-approvals';
  
  // Organizer routes
  static const String organizerDashboard = '/organizer/dashboard';
  static const String organizerCreateEvent = '/organizer/create-event';
  static const String organizerMyEvents = '/organizer/my-events';
  static const String organizerEventDetails = '/organizer/event-details';
  static const String organizerCommittee = '/organizer/committee';
  static const String organizerAttendees = '/organizer/attendees';
  static const String organizerGallery = '/organizer/gallery';
  static const String organizerQRScanner = '/organizer/qr-scanner';
  static const String organizerAddCommitteeMember = '/organizer/add-committee-member';
  
  // Committee routes
  static const String committeeDashboard = '/committee/dashboard';
  static const String committeeEvents = '/committee/events';
  static const String committeeEventDetails = '/committee/event-details';
  
  // User routes
  static const String userHome = '/user/home';
  static const String userEventDetails = '/user/event-details';
  static const String userGallery = '/user/gallery';
  static const String userMyTickets = '/user/my-tickets';
  static const String userNotifications = '/user/notifications';
  static const String userProfile = '/user/profile';
  static const String userEditProfile = '/user/edit-profile';
  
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
      // Allow committee, organizer, admin, and regular users (who may have committee assignments)
      return role == UserRole.committee || 
             role == UserRole.organizer || 
             role == UserRole.admin ||
             role == UserRole.user; // Users can access if they have committee assignments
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

  // Route generator
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      // Auth routes
      case splash:
        return MaterialPageRoute(builder: (_) => const AuthWrapper());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());

      // Admin routes
      case adminDashboard:
        return MaterialPageRoute(builder: (_) => const AdminDashboardScreen());
      case adminEvents:
        return MaterialPageRoute(builder: (_) => const AdminEventManagementScreen());
      case adminEventDetails:
        final eventId = settings.arguments as String?;
        return MaterialPageRoute(
          builder: (_) => OrganizerEventDetailsScreen(eventId: eventId ?? ''),
        );
      case adminUsers:
        return MaterialPageRoute(builder: (_) => const AdminUserManagementScreen());
      case adminCategories:
        return MaterialPageRoute(builder: (_) => const AdminCategoryManagementScreen());
      case adminReports:
        return MaterialPageRoute(builder: (_) => const AdminReportsScreen());

      // Organizer routes
      case organizerDashboard:
        return MaterialPageRoute(builder: (_) => const OrganizerDashboardScreen());
      case organizerCreateEvent:
        return MaterialPageRoute(builder: (_) => const CreateEventScreen());
      case organizerMyEvents:
        return MaterialPageRoute(builder: (_) => const MyEventsScreen());
      case organizerEventDetails:
        final eventId = settings.arguments as String?;
        return MaterialPageRoute(
          builder: (_) => OrganizerEventDetailsScreen(eventId: eventId ?? ''),
        );
      case organizerAttendees:
        final eventId = settings.arguments as String?; // Optional: null shows all attendees
        return MaterialPageRoute(
          builder: (_) => AttendeesScreen(eventId: eventId),
        );
      case organizerCommittee:
        final eventId = settings.arguments as String?; // Optional: null shows all committee
        return MaterialPageRoute(
          builder: (_) => CommitteeScreen(eventId: eventId),
        );
      case organizerGallery:
        final eventId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => GalleryScreen(eventId: eventId),
        );
      case organizerQRScanner:
        final eventId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => QRScannerScreen(eventId: eventId),
        );
      case organizerAddCommitteeMember:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => AddCommitteeMemberScreen(
            eventId: args['eventId'] as String,
            eventTitle: args['eventTitle'] as String,
          ),
        );

      // Committee routes
      case committeeDashboard:
        return MaterialPageRoute(builder: (_) => const CommitteeDashboardScreen());
      case committeeEventDetails:
        final eventId = settings.arguments as String?;
        return MaterialPageRoute(
          builder: (_) => CommitteeEventDetailsScreen(eventId: eventId ?? ''),
        );

      // User routes
      case userHome:
        return MaterialPageRoute(builder: (_) => const UserHomeScreen());
      case userEventDetails:
        final eventId = settings.arguments as String?;
        return MaterialPageRoute(
          builder: (_) => EventDetailsScreen(eventId: eventId ?? ''),
        );
      case userGallery:
        final eventId = settings.arguments as String?;
        return MaterialPageRoute(
          builder: (_) => UserGalleryScreen(eventId: eventId ?? ''),
        );
      case userMyTickets:
        return MaterialPageRoute(builder: (_) => const MyTicketsScreen());
      case userNotifications:
        return MaterialPageRoute(builder: (_) => const NotificationsScreen());
      case userProfile:
        return MaterialPageRoute(builder: (_) => const ProfileScreen());
      case userEditProfile:
        return MaterialPageRoute(builder: (_) => const EditProfileScreen());

      // Admin approval routes
      case adminUserApprovals:
        return MaterialPageRoute(builder: (_) => const UserApprovalScreen());

      // Default/fallback
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('Route ${settings.name} not found'),
            ),
          ),
        );
    }
  }
}
