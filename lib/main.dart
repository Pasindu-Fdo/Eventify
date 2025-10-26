import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/event_service.dart';
import 'services/ticket_service.dart';
import 'services/category_service.dart';
import 'services/committee_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'core/constants/app_constants.dart';
import 'core/routes/app_router.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/user/home_screen.dart';
import 'screens/user/event_details_screen.dart';
import 'screens/user/my_tickets_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const EventifyApp());
}

class EventifyApp extends StatelessWidget {
  const EventifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<EventService>(create: (_) => EventService()),
        Provider<TicketService>(create: (_) => TicketService()),
        Provider<CategoryService>(create: (_) => CategoryService()),
        Provider<CommitteeService>(create: (_) => CommitteeService()),
        Provider<NotificationService>(create: (_) => NotificationService()),
        Provider<StorageService>(create: (_) => StorageService()),
      ],
      child: MaterialApp(
        title: 'Eventify - Campus Event Manager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
          useMaterial3: true,
          scaffoldBackgroundColor: AppColors.background,
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.paddingL,
                vertical: AppDimensions.paddingM,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
          cardTheme: CardThemeData(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            ),
          ),
        ),
        initialRoute: AppRouter.login,
        routes: {
          AppRouter.login: (context) => const LoginScreen(),
          AppRouter.register: (context) => const RegisterScreen(),
          AppRouter.userHome: (context) => const UserHomeScreen(),
          AppRouter.userMyTickets: (context) => const MyTicketsScreen(),
        },
        onGenerateRoute: (settings) {
          // Handle routes that require arguments
          if (settings.name == AppRouter.userEventDetails) {
            final eventId = settings.arguments as String;
            return MaterialPageRoute(
              builder: (context) => EventDetailsScreen(eventId: eventId),
            );
          }
          return null;
        },
      ),
    );
  }
}
