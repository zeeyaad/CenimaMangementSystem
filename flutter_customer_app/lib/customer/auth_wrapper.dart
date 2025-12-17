import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'auth_screen.dart';
import 'customer_home.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        // Wait for role loading if user is logged in
        if (provider.isLoggedIn && provider.isRoleLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Check if user is logged in AND is a customer
        if (provider.isLoggedIn && provider.userRole == 'customer') {
          return const CustomerHomeScreen();
        } else {
          return const AuthScreen();
        }
      },
    );
  }
}
