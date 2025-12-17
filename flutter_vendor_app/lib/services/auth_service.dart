import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'firebase_service.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  late final FirebaseAuth _auth;
  late final FirebaseService _firebaseService;

  // Initialize auth service - call this after Firebase is ready
  void _ensureInitialized() {
    try {
      _auth = FirebaseAuth.instance;
      _firebaseService = FirebaseService();
    } catch (e) {
      print('⚠️ FirebaseAuth not available: $e');
    }
  }

  // Get current user
  User? get currentUser {
    _ensureInitialized();
    try {
      return _auth.currentUser;
    } catch (e) {
      print('⚠️ Cannot get current user: $e');
      return null;
    }
  }

  // Check if user is logged in
  bool get isLoggedIn {
    _ensureInitialized();
    try {
      return _auth.currentUser != null;
    } catch (e) {
      return false;
    }
  }

  // Stream for auth state changes
  Stream<User?> get authStateChanges {
    _ensureInitialized();
    try {
      return _auth.authStateChanges();
    } catch (e) {
      print('⚠️ Auth state stream not available: $e');
      return Stream.value(null);
    }
  }

  // Register with email, password, and role
  Future<User?> registerWithEmail(
    String email,
    String password, {
    String role = 'customer',
  }) async {
    try {
      _ensureInitialized();
      print('Registering user: $email with role: $role');
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      // Create user document in Firestore with role
      if (userCredential.user != null) {
        final userDoc = {
          'uid': userCredential.user!.uid,
          'email': email,
          'role': role,
          'createdAt': FieldValue.serverTimestamp(),
        };

        print(
          'Creating user document in Firestore for UID: ${userCredential.user!.uid}',
        );
        await _firebaseService.firestore
            .collection('users')
            .doc(userCredential.user!.uid)
            .set(userDoc);
        print('✓ User document created successfully with role: $role');
      }

      return userCredential.user;
    } catch (e) {
      print('Registration error: $e');
      rethrow;
    }
  }

  // Login with email and password
  Future<User?> loginWithEmail(String email, String password) async {
    try {
      _ensureInitialized();
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return userCredential.user;
    } catch (e) {
      print('Login error: $e');
      rethrow;
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      _ensureInitialized();
      await _auth.signOut();
    } catch (e) {
      print('Logout error: $e');
      rethrow;
    }
  }

  // Get user ID
  String? get userId {
    _ensureInitialized();
    try {
      return _auth.currentUser?.uid;
    } catch (e) {
      return null;
    }
  }

  // Get user email
  String? get userEmail {
    _ensureInitialized();
    try {
      return _auth.currentUser?.email;
    } catch (e) {
      return null;
    }
  }

  // Get user role from Firestore
  Future<AppUser?> getUserRole(String uid) async {
    try {
      _ensureInitialized();
      final doc = await _firebaseService.firestore
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists) {
        return AppUser.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting user role: $e');
      return null;
    }
  }

  // Update user role (for existing users or admin functionality)
  Future<void> updateUserRole(String uid, String role) async {
    try {
      _ensureInitialized();
      await _firebaseService.firestore.collection('users').doc(uid).update({
        'role': role,
      });
    } catch (e) {
      print('Error updating user role: $e');
      rethrow;
    }
  }
}
