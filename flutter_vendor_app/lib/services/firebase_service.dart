import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  // Lazy-load Firebase instances to avoid errors when Firebase isn't initialized
  late final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late final FirebaseAuth _auth = FirebaseAuth.instance;
  late final FirebaseStorage _storage = FirebaseStorage.instance;
  late final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Getters - with try-catch for demo mode
  FirebaseFirestore get firestore {
    try {
      return _firestore;
    } catch (e) {
      print('⚠️ FirebaseFirestore not available in demo mode');
      rethrow;
    }
  }

  FirebaseAuth get auth {
    try {
      return _auth;
    } catch (e) {
      print('⚠️ FirebaseAuth not available in demo mode');
      rethrow;
    }
  }

  FirebaseStorage get storage {
    try {
      return _storage;
    } catch (e) {
      print('⚠️ FirebaseStorage not available in demo mode');
      rethrow;
    }
  }

  FirebaseMessaging get messaging {
    try {
      return _messaging;
    } catch (e) {
      print('⚠️ FirebaseMessaging not available in demo mode');
      rethrow;
    }
  }

  // Initialize Firebase (optional - already initialized in main.dart)
  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      print('Firebase initialized successfully');
    } catch (e) {
      print('Error initializing Firebase: $e');
      rethrow;
    }
  }
}
