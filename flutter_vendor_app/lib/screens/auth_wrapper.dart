import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'auth_screen.dart';
import '../vendor/vendor_home.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        // While checking authentication state
        if (provider.isRoleLoading && provider.currentUser == null) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Initializing...'),
                ],
              ),
            ),
          );
        }

        // User is not logged in
        if (provider.currentUser == null || !provider.isLoggedIn) {
          return const AuthScreen();
        }

        // User is logged in and is a vendor - show vendor home
        if (provider.isVendor) {
          return const VendorHomeScreen();
        }

        // User is logged in but not a vendor - show vendor home anyway
        return const VendorHomeScreen();
      },
    );
  }
}
