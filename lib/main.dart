import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';

// Services
import 'package:med_app/services/auth_service.dart';
import 'package:med_app/services/firestore_service.dart';
import 'package:med_app/services/fcm_service.dart';

// Screens
import 'package:med_app/screens/auth/login_screen.dart';
import 'package:med_app/screens/auth/link_account_screen.dart';
import 'package:med_app/screens/elder/elder_main_layout.dart';
import 'package:med_app/screens/caregiver/dashboard_screen.dart';
import 'package:med_app/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print("Firebase initialized successfully");
    
    // Initialize FCM
    final fcmService = FCMService();
    await fcmService.init();
    
  } catch (e) {
    print("Firebase initialization error: $e");
  }

  runApp(const MedApp());
}

class MedApp extends StatelessWidget {
  const MedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>(create: (_) => AuthService()),
        Provider<FirestoreService>(create: (_) => FirestoreService()),
      ],
      child: MaterialApp(
        title: 'MedApp',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.teal,
            brightness: Brightness.light,
          ),
          useMaterial3: true,
          fontFamily: 'Roboto',
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    if (authService.currentUser == null) {
      return const LoginScreen();
    }

    // Check if account needs linking
    if (authService.currentUser!.linkedUserId == null) {
      return const LinkAccountScreen();
    }

    // Route based on role
    if (authService.currentUser!.role == 'elder') {
      return const ElderMainLayout();
    } else {
      return const CaregiverDashboardScreen();
    }
  }
}















