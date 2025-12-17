import 'package:cloud_firestore/cloud_firestore.dart';

/// Service to initialize Firestore collections and rules
/// Run this once during app setup or manually in Firebase Console
class FirestoreInitService {
  static final FirestoreInitService _instance =
      FirestoreInitService._internal();

  factory FirestoreInitService() => _instance;
  FirestoreInitService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Initialize Firestore collections
  /// Call this once during app startup to ensure collections exist
  Future<void> initializeCollections() async {
    try {
      print('✓ Initializing Firestore collections...');

      // Create collections if they don't exist
      await _createCollectionIfNotExists('users');
      await _createCollectionIfNotExists('movies');
      await _createCollectionIfNotExists('bookings');
      await _createCollectionIfNotExists('vendors');
      await _createCollectionIfNotExists('seat_availability');
      await _createCollectionIfNotExists('seat_reservations');

      print('✓ All collections initialized successfully');
    } catch (e) {
      print('✗ Error initializing collections: $e');
      rethrow;
    }
  }

  /// Create a collection by adding a document (collections auto-create in Firestore)
  Future<void> _createCollectionIfNotExists(String collectionName) async {
    try {
      final docRef = _firestore.collection(collectionName).doc('_init');
      final docSnapshot = await docRef.get();

      if (!docSnapshot.exists) {
        // Add initialization document
        await docRef.set({
          'initialized': true,
          'createdAt': FieldValue.serverTimestamp(),
          'description': 'Collection initialization document',
        });
        print('✓ Created collection: $collectionName');
      } else {
        print('✓ Collection already exists: $collectionName');
      }
    } catch (e) {
      print('✗ Error creating collection $collectionName: $e');
    }
  }

  /// Add Firestore security rules (run this in Firebase Console)
  /// Copy and paste these rules in Firebase Console > Firestore Database > Rules
  static const String firestoreSecurityRules = '''
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Allow authenticated users to read/write their own user document
    match /users/{userId} {
      allow read: if request.auth.uid == userId;
      allow write: if request.auth.uid == userId && resource == null;
      allow update: if request.auth.uid == userId;
    }

    // Public read for movies, only vendors can write
    match /movies/{document=**} {
      allow read: if request.auth != null;
      allow create: if request.auth.token.email != null && 
                       get(/databases/\$(database)/documents/users/\$(request.auth.uid)).data.role == 'vendor';
      allow update, delete: if request.auth.uid == resource.data.vendorId;
    }

    // Users can read their own bookings
    match /bookings/{bookingId} {
      allow read: if request.auth.uid == resource.data.userId || 
                     get(/databases/\$(database)/documents/users/\$(request.auth.uid)).data.role == 'vendor';
      allow create: if request.auth != null;
      allow update: if request.auth.uid == resource.data.userId;
    }

    // Vendor information
    match /vendors/{vendorId} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == vendorId;
    }

    // Seat availability - readable by all authenticated users
    match /seat_availability/{document=**} {
      allow read: if request.auth != null;
      allow write: if request.auth.token.email != null;
    }

    // Seat reservations
    match /seat_reservations/{document=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null;
    }

    // Deny all other access
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
''';

  /// Print Firestore security rules to console
  static void printSecurityRules() {
    print('\n╔════════════════════════════════════════════════════════════╗');
    print('║  COPY THESE SECURITY RULES TO FIREBASE CONSOLE             ║');
    print('╚════════════════════════════════════════════════════════════╝\n');
    print(firestoreSecurityRules);
    print(
      '\n📌 Steps to add rules:\n'
      '1. Go to Firebase Console: https://console.firebase.google.com/\n'
      '2. Select your project\n'
      '3. Go to Firestore Database > Rules\n'
      '4. Delete existing rules and paste the above rules\n'
      '5. Click "Publish"\n',
    );
  }
}
