import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'providers/app_provider.dart';
import 'vendor/vendor_home.dart';
import 'vendor/booking_management_screen.dart';
import 'vendor/add_movie_screen.dart';

bool _firebaseInitialized = false;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    _firebaseInitialized = true;
    print('✓ Firebase initialized successfully');
  } catch (e) {
    print('⚠️ Firebase not configured - Running in demo mode');
    print('Error: $e');
    _firebaseInitialized = false;
  }

  runApp(const VendorApp());
}

class VendorApp extends StatelessWidget {
  const VendorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AppProvider(firebaseEnabled: _firebaseInitialized)
        ..initializeAuth()
        ..initializeNotifications(),
      child: MaterialApp(
        title: 'Cinema Management - Vendor',
        theme: ThemeData(primarySwatch: Colors.orange),
        home: Builder(
          builder: (context) {
            // Ensure AppProvider is initialized before rendering
            return const VendorAppWrapper();
          },
        ),
        routes: {
          '/home': (context) => const VendorHomeScreen(),
          '/booking_management': (context) => const BookingManagementScreen(),
          '/add_movie': (context) => const AddMovieScreen(),
        },
      ),
    );
  }
}

class VendorAppWrapper extends StatelessWidget {
  const VendorAppWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return const VendorHomeScreen();
  }
}
