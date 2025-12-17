import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class VendorSetupService {
  static final VendorSetupService _instance = VendorSetupService._internal();
  factory VendorSetupService() => _instance;
  VendorSetupService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Method to create vendor account (for admin use)
  // This should be called from Firebase Console or a separate admin panel
  Future<void> createVendorAccount({
    required String email,
    required String password,
    required String cinemaName,
    required String contactPerson,
    required String phoneNumber,
  }) async {
    try {
      print('Creating vendor account for: $email');

      // Create auth account
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      if (userCredential.user != null) {
        // Create user document with vendor role
        await _firestore.collection('users').doc(userCredential.user!.uid).set({
          'uid': userCredential.user!.uid,
          'email': email,
          'role': 'vendor',
          'cinemaName': cinemaName,
          'contactPerson': contactPerson,
          'phoneNumber': phoneNumber,
          'createdAt': FieldValue.serverTimestamp(),
          'isActive': true,
        });

        print(
          '✓ Vendor account created successfully: $email with UID: ${userCredential.user!.uid}',
        );
      }
    } catch (e) {
      print('✗ Error creating vendor account: $e');
      rethrow;
    }
  }

  // Method to check if vendor setup is needed (for demo purposes)
  Future<bool> checkIfVendorSetupNeeded() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'vendor')
          .limit(1)
          .get();

      return snapshot.docs.isEmpty;
    } catch (e) {
      print('Error checking vendor setup: $e');
      return true;
    }
  }

  // Create demo vendor accounts for testing
  Future<void> createDemoVendorAccounts() async {
    final demoVendors = [
      {
        'email': 'zed@gmail.com',
        'password': 'pass1234',
        'cinemaName': 'Grand Cinema',
        'contactPerson': 'Zed Admin',
        'phoneNumber': '+1234567890',
      },
      {
        'email': 'vendor@cinema.com',
        'password': 'vendor123',
        'cinemaName': 'Movie Palace',
        'contactPerson': 'Sarah Johnson',
        'phoneNumber': '+0987654321',
      },
    ];

    for (var vendor in demoVendors) {
      try {
        // Check if account already exists
        try {
          await _auth.signInWithEmailAndPassword(
            email: vendor['email']!,
            password: vendor['password']!,
          );
          print('⚠ Vendor ${vendor['email']} already exists, skipping...');
          await _auth.signOut();
        } catch (e) {
          // Account doesn't exist, create it
          await createVendorAccount(
            email: vendor['email']!,
            password: vendor['password']!,
            cinemaName: vendor['cinemaName']!,
            contactPerson: vendor['contactPerson']!,
            phoneNumber: vendor['phoneNumber']!,
          );
        }
      } catch (e) {
        print('✗ Failed to create vendor ${vendor['email']}: $e');
      }
    }
  }

  // Get vendor info
  Future<Map<String, dynamic>?> getVendorInfo(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      print('Error getting vendor info: $e');
      return null;
    }
  }

  // Update vendor info
  Future<void> updateVendorInfo(
    String uid, {
    String? cinemaName,
    String? contactPerson,
    String? phoneNumber,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      if (cinemaName != null) updateData['cinemaName'] = cinemaName;
      if (contactPerson != null) updateData['contactPerson'] = contactPerson;
      if (phoneNumber != null) updateData['phoneNumber'] = phoneNumber;
      updateData['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore.collection('users').doc(uid).update(updateData);
      print('✓ Vendor info updated successfully');
    } catch (e) {
      print('✗ Error updating vendor info: $e');
      rethrow;
    }
  }

  // Deactivate vendor account
  Future<void> deactivateVendor(String uid) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'isActive': false,
        'deactivatedAt': FieldValue.serverTimestamp(),
      });
      print('✓ Vendor account deactivated');
    } catch (e) {
      print('✗ Error deactivating vendor: $e');
      rethrow;
    }
  }

  // Activate vendor account
  Future<void> activateVendor(String uid) async {
    try {
      await _firestore.collection('users').doc(uid).update({'isActive': true});
      print('✓ Vendor account activated');
    } catch (e) {
      print('✗ Error activating vendor: $e');
      rethrow;
    }
  }

  // List all vendors
  Future<List<Map<String, dynamic>>> listAllVendors() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'vendor')
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      print('Error listing vendors: $e');
      return [];
    }
  }
}
