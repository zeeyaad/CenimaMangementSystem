import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import '../services/firebase_storage_service.dart';
import '../services/notification_service.dart';
import '../services/vendor_setup_service.dart';
import '../services/firestore_init_service.dart';
import '../services/movie_debug_service.dart';
import '../models/movie_model.dart';
import '../models/booking_model.dart';
import '../models/seat_availability.dart';
import '../models/seat_reservation.dart';
import '../models/user_model.dart';

class AppProvider with ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  final bool firebaseEnabled;

  AppProvider({this.firebaseEnabled = true});

  List<Movie> _movies = [];
  List<Booking> _bookings = [];
  User? _currentUser;
  bool _isLoading = false;
  bool _isAuthLoading = false;
  String? _authError;

  // Booking-related properties
  List<Booking> _userBookings = [];
  SeatAvailability? _currentSeatAvailability;
  bool _isBooking = false;

  // Analytics properties
  List<Map<String, dynamic>> _movieAnalytics = [];
  List<Map<String, dynamic>> _dailyAnalytics = [];
  bool _isLoadingAnalytics = false;

  // Reservation properties
  List<SeatReservation> _activeReservations = [];
  Timer? _reservationCleanupTimer;

  // Role properties
  AppUser? _currentAppUser;
  String? _userRole;
  bool _isRoleLoading = false;

  // Real-time stream subscriptions
  StreamSubscription<QuerySnapshot>? _moviesSubscription;
  StreamSubscription<QuerySnapshot>? _bookingsSubscription;
  StreamSubscription<QuerySnapshot>? _analyticsSubscription;

  // Getters
  List<Movie> get movies => _movies;
  List<Booking> get bookings => _bookings;
  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthLoading => _isAuthLoading;
  String? get authError => _authError;
  bool get isLoggedIn => _authService.isLoggedIn;
  List<Booking> get userBookings => _userBookings;
  SeatAvailability? get currentSeatAvailability => _currentSeatAvailability;
  bool get isBooking => _isBooking;
  List<Map<String, dynamic>> get movieAnalytics => _movieAnalytics;
  List<Map<String, dynamic>> get dailyAnalytics => _dailyAnalytics;
  bool get isLoadingAnalytics => _isLoadingAnalytics;
  List<SeatReservation> get activeReservations => _activeReservations;
  AppUser? get currentAppUser => _currentAppUser;
  String? get userRole => _userRole;
  bool get isRoleLoading => _isRoleLoading;
  bool get isVendor => _userRole == 'vendor';
  bool get isCustomer => _userRole == 'customer';

  @override
  void dispose() {
    _reservationCleanupTimer?.cancel();
    _moviesSubscription?.cancel();
    _bookingsSubscription?.cancel();
    _analyticsSubscription?.cancel();
    super.dispose();
  }

  // Initialize auth state
  void initializeAuth() {
    if (!firebaseEnabled) {
      print('📱 Firebase disabled - loading demo data');
      _loadDemoData();
      return;
    }

    try {
      // Initialize Firestore collections on app startup
      _initializeFirestoreCollections();

      _currentUser = _authService.currentUser;

      // Listen to auth state changes
      _authService.authStateChanges.listen((User? user) {
        print('🔔 Auth state changed: user = ${user?.email}');
        _currentUser = user;

        if (user != null) {
          print('✓ User logged in: ${user.email} (UID: ${user.uid})');
          // User is logged in, get their role
          _loadAndFetchUserData(user.uid);
        } else {
          print('✓ User logged out');
          // User logged out
          _currentAppUser = null;
          _userRole = null;
          _userBookings.clear();
          _movies.clear();
          notifyListeners();
        }
      });
    } catch (e) {
      print('⚠️ Firebase Auth not available - loading demo data');
      _loadDemoData();
    }
  }

  // Initialize Firestore collections
  Future<void> _initializeFirestoreCollections() async {
    try {
      await FirestoreInitService().initializeCollections();
    } catch (e) {
      print('Warning: Could not initialize Firestore collections: $e');
      // This is not critical - app can still work if collections already exist
    }
  }

  // Helper method to load role and fetch user data
  Future<void> _loadAndFetchUserData(String uid) async {
    try {
      await _loadUserRole(uid);

      // Fetch user-specific data based on role
      if (isCustomer) {
        _fetchUserBookings(uid); // Real-time listener
      } else if (isVendor) {
        fetchMovies(); // Vendor needs movies list - real-time listener
      }
    } catch (e) {
      print('Error loading user data: $e');
    }
  }

  // Initialize notifications
  Future<void> initializeNotifications() async {
    if (!firebaseEnabled) {
      print('📱 Firebase disabled - notifications skipped');
      return;
    }
    try {
      await NotificationService().initialize();
      await NotificationService().subscribeToVendorTopic();
    } catch (e) {
      print('⚠️ Notification initialization failed (not critical): $e');
    }
  }

  // Initialize reservation system
  void initializeReservationSystem() {
    // Clean up expired reservations every minute
    _reservationCleanupTimer = Timer.periodic(const Duration(minutes: 1), (
      timer,
    ) {
      _cleanupExpiredReservations();
    });
  }

  // Authentication Methods
  Future<void> register(String email, String password, String role) async {
    try {
      _setAuthLoading(true);
      _clearAuthError();

      // Always register as customer
      await _authService.registerWithEmail(email, password, role: 'customer');

      _setAuthLoading(false);
    } catch (e) {
      _setAuthLoading(false);
      _setAuthError(_getAuthErrorMessage(e));
      rethrow;
    }
  }

  Future<void> login(String email, String password) async {
    try {
      print('🔐 Starting login for: $email');
      _setAuthLoading(true);
      _clearAuthError();

      await _authService.loginWithEmail(email, password);
      print('✓ Firebase login successful, waiting for auth state listener...');

      // Role will be loaded automatically via the auth state listener
      _setAuthLoading(false);
      print('✓ Auth loading set to false');
    } catch (e) {
      print('✗ Login failed: $e');
      _setAuthLoading(false);
      _setAuthError(_getAuthErrorMessage(e));
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _authService.logout();
      _currentUser = null;
      _bookings.clear();
      notifyListeners();
    } catch (e) {
      print('Logout error: $e');
      rethrow;
    }
  }

  // Helper methods for auth state
  void _setAuthLoading(bool loading) {
    _isAuthLoading = loading;
    notifyListeners();
  }

  void _setAuthError(String error) {
    _authError = error;
    notifyListeners();
  }

  void _clearAuthError() {
    _authError = null;
    notifyListeners();
  }

  String _getAuthErrorMessage(dynamic error) {
    print('Full error object: $error');
    print('Error type: ${error.runtimeType}');

    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'This email is already registered.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'operation-not-allowed':
          return 'Email/password accounts are not enabled.';
        case 'weak-password':
          return 'Password is too weak. Please use a stronger password.';
        case 'user-not-found':
          return 'No user found with this email.';
        case 'wrong-password':
          return 'Incorrect password. Please try again.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        default:
          return 'Auth Error: ${error.message}';
      }
    }

    if (error is FirebaseException) {
      return 'Firebase Error: ${error.message}';
    }

    return 'Error: ${error.toString()}';
  }

  // Load user role from Firestore
  Future<void> _loadUserRole(String uid) async {
    _isRoleLoading = true;
    notifyListeners();

    try {
      print('📋 Loading user role for UID: $uid');
      _currentAppUser = await _authService.getUserRole(uid);

      if (_currentAppUser != null) {
        _userRole = _currentAppUser!.role;
        print('✓ Loaded role: $_userRole for ${_currentAppUser!.email}');
      } else {
        print('⚠ No user document found, will create default');
        // User doesn't have role document yet - create one
        if (_currentUser != null) {
          _currentAppUser = AppUser(
            uid: _currentUser!.uid,
            email: _currentUser!.email!,
            role: 'customer',
            createdAt: DateTime.now(),
          );

          try {
            await _firebaseService.firestore
                .collection('users')
                .doc(_currentUser!.uid)
                .set(_currentAppUser!.toMap());
            _userRole = 'customer';
            print('✓ Created default customer profile');
          } catch (e) {
            print('✗ Error creating user document: $e');
            // Still set role so user can login
            _userRole = 'customer';
          }
        }
      }

      // Load additional vendor info if user is vendor
      if (isVendor) {
        await _loadVendorInfo(uid);
      }
    } catch (e) {
      print('✗ Error loading user role: $e');
      // Default to customer so user can still login
      _userRole = 'customer';
      if (_currentUser != null) {
        _currentAppUser = AppUser(
          uid: _currentUser!.uid,
          email: _currentUser!.email!,
          role: 'customer',
          createdAt: DateTime.now(),
        );
      }
    } finally {
      _isRoleLoading = false;
      print('✓ Role loading complete. isRoleLoading set to false');
      notifyListeners();
    }
  }

  // Load vendor-specific information
  Future<void> _loadVendorInfo(String uid) async {
    try {
      final vendorInfo = await VendorSetupService().getVendorInfo(uid);
      if (vendorInfo != null) {
        // Store vendor info if needed for future use
        print('✓ Vendor info loaded: ${vendorInfo['cinemaName']}');
      }
    } catch (e) {
      print('Error loading vendor info: $e');
    }
  }

  // Fetch user's bookings
  void _fetchUserBookings(String userId) {
    try {
      // Cancel previous subscription if any
      _bookingsSubscription?.cancel();

      // Listen to real-time bookings updates
      _bookingsSubscription = _firebaseService.firestore
          .collection('bookings')
          .where('userId', isEqualTo: userId)
          .orderBy('bookedAt', descending: true)
          .snapshots()
          .listen(
            (snapshot) {
              print(
                '📅 Real-time bookings update: ${snapshot.docs.length} bookings',
              );

              _bookings = snapshot.docs.map((doc) {
                return Booking.fromFirestore(doc);
              }).toList();

              notifyListeners();
              print('✓ Successfully loaded ${_bookings.length} bookings');
            },
            onError: (e) {
              print('Error listening to user bookings: $e');
            },
          );
    } catch (e) {
      print('Error setting up bookings listener: $e');
    }
  }

  // Movies Management - Real-Time Listener
  void fetchMovies() {
    _isLoading = true;
    notifyListeners();

    try {
      // If Firebase is not enabled, use demo data
      if (!firebaseEnabled) {
        print('📱 Firebase disabled - using demo movies');
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Cancel previous subscription if any
      _moviesSubscription?.cancel();

      // Listen to real-time movies updates
      _moviesSubscription = _firebaseService.firestore
          .collection('movies')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen(
            (snapshot) {
              print(
                '🎬 Real-time movies update: ${snapshot.docs.length} movies',
              );

              _movies = snapshot.docs
                  .map((doc) {
                    try {
                      return Movie.fromFirestore(doc);
                    } catch (e) {
                      print('Error parsing movie ${doc.id}: $e');
                      return null;
                    }
                  })
                  .whereType<Movie>()
                  .toList();

              _isLoading = false;
              notifyListeners();
              print('✓ Successfully loaded ${_movies.length} movies');
            },
            onError: (e) {
              print('✗ Error listening to movies: $e');

              // Fallback: Try without ordering
              _moviesSubscription?.cancel();
              _moviesSubscription = _firebaseService.firestore
                  .collection('movies')
                  .snapshots()
                  .listen(
                    (snapshot) {
                      print(
                        '🎬 Real-time movies update (no order): ${snapshot.docs.length} movies',
                      );

                      _movies = snapshot.docs
                          .map((doc) {
                            try {
                              return Movie.fromFirestore(doc);
                            } catch (e) {
                              print('Error parsing movie ${doc.id}: $e');
                              return null;
                            }
                          })
                          .whereType<Movie>()
                          .toList();

                      _isLoading = false;
                      notifyListeners();
                    },
                    onError: (fallbackError) {
                      print(
                        '✗ Fallback movies listener failed: $fallbackError',
                      );
                      _isLoading = false;
                      _movies = [];
                      notifyListeners();
                    },
                  );
            },
          );
    } catch (e) {
      print('✗ Error setting up movies listener: $e');
      _isLoading = false;
      _movies = [];
      notifyListeners();
    }
  }

  Future<void> addMovie(Movie movie) async {
    try {
      // Add to Firestore
      final docRef = await _firebaseService.firestore
          .collection('movies')
          .add(movie.toMap());

      // Update local state with the generated ID
      final newMovie = movie.copyWith(id: docRef.id);
      _movies.insert(0, newMovie); // Add to beginning of list

      notifyListeners();
    } catch (e) {
      print('Error adding movie: $e');
      rethrow;
    }
  }

  Future<void> deleteMovie(String movieId) async {
    try {
      print('Starting movie deletion for ID: $movieId');

      // Get movie data to delete image from storage
      final movie = _movies.firstWhere((m) => m.id == movieId);
      print('Found movie: ${movie.title}');

      // Delete image from Firebase Storage if it's not a default image
      if (movie.imageUrl.isNotEmpty && !movie.imageUrl.contains('default')) {
        print('Deleting image from Firebase Storage: ${movie.imageUrl}');
        try {
          await FirebaseStorageService.deleteMovieImage(movie.imageUrl);
          print('✓ Image deleted successfully');
        } catch (e) {
          print('⚠ Error deleting image (continuing with movie deletion): $e');
          // Don't fail the entire operation if image deletion fails
        }
      }

      // Delete movie from Firestore
      print('Deleting movie document from Firestore...');
      await _firebaseService.firestore
          .collection('movies')
          .doc(movieId)
          .delete();
      print('✓ Movie deleted from Firestore successfully');

      // Remove from local state
      _movies.removeWhere((m) => m.id == movieId);
      print('✓ Movie removed from local state');

      notifyListeners();
      print('✓ Delete complete and UI updated');
    } catch (e) {
      print('✗ Error deleting movie: $e');
      rethrow;
    }
  }

  // Real-time seat availability stream with reservations
  Stream<SeatAvailability> getSeatAvailabilityStream(
    String movieId,
    String timeSlot,
  ) {
    return _firebaseService.firestore
        .collection('seat_availability')
        .doc('${movieId}_$timeSlot')
        .snapshots()
        .asyncMap((snapshot) async {
          if (snapshot.exists) {
            final availability = SeatAvailability.fromFirestore(
              snapshot.data()!,
            );

            // Get active reservations for this movie and time slot
            final reservations = await _getActiveReservationsForMovie(
              movieId,
              timeSlot,
            );
            availability.reservedSeats.clear();
            availability.reservedSeats.addAll(
              reservations.expand((res) => res.reservedSeats).toList(),
            );

            return availability;
          } else {
            // Return empty availability if no record exists
            return SeatAvailability(
              movieId: movieId,
              timeSlot: timeSlot,
              bookedSeats: [],
              reservedSeats: [],
            );
          }
        });
  }

  // Book seats method
  Future<void> bookSeats({
    required String movieId,
    required String movieTitle,
    required String timeSlot,
    required List<int> seatNumbers,
  }) async {
    if (_currentUser == null) {
      throw Exception('User must be logged in to book seats');
    }

    if (seatNumbers.isEmpty) {
      throw Exception('Please select at least one seat');
    }

    _isBooking = true;
    notifyListeners();

    String bookingId = '';

    try {
      // Check if seats are still available
      final availabilityRef = _firebaseService.firestore
          .collection('seat_availability')
          .doc('${movieId}_$timeSlot');

      // Use transaction to ensure seat availability
      await _firebaseService.firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(availabilityRef);
        List<int> currentBookedSeats = [];

        if (snapshot.exists) {
          currentBookedSeats = List<int>.from(
            snapshot.data()!['bookedSeats'] ?? [],
          );
        }

        // Check for seat conflicts
        final conflictingSeats = seatNumbers
            .where((seat) => currentBookedSeats.contains(seat))
            .toList();
        if (conflictingSeats.isNotEmpty) {
          throw Exception(
            'Seats ${conflictingSeats.join(', ')} are no longer available. Please select different seats.',
          );
        }

        // Update booked seats
        final updatedBookedSeats = [...currentBookedSeats, ...seatNumbers];

        transaction.set(availabilityRef, {
          'movieId': movieId,
          'timeSlot': timeSlot,
          'bookedSeats': updatedBookedSeats,
          'totalSeats': 47,
          'lastUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });

      // Create booking record
      final booking = Booking(
        movieId: movieId,
        movieTitle: movieTitle,
        timeSlot: timeSlot,
        seatNumbers: seatNumbers,
        userId: _currentUser!.uid,
        userEmail: _currentUser!.email!,
        bookedAt: DateTime.now(),
        totalPrice: seatNumbers.length * 15.0,
      );

      final bookingRef = await _firebaseService.firestore
          .collection('bookings')
          .add(booking.toMap());

      bookingId = bookingRef.id;
      // Refresh user bookings via real-time listener
      _fetchUserBookings(_currentUser!.uid);

      // Send notification to vendor
      await _sendBookingNotification(
        movieTitle,
        timeSlot,
        seatNumbers.length,
        seatNumbers,
        bookingId,
      );

      _isBooking = false;
      notifyListeners();
    } catch (e) {
      _isBooking = false;
      notifyListeners();
      rethrow;
    }
  }

  // Enhanced notification method
  Future<void> _sendBookingNotification(
    String movieTitle,
    String timeSlot,
    int seatsBooked,
    List<int> seatNumbers,
    String bookingId,
  ) async {
    try {
      await NotificationService().sendBookingNotification(
        movieTitle: movieTitle,
        timeSlot: timeSlot,
        seatsBooked: seatsBooked,
        seatNumbers: seatNumbers,
        bookingId: bookingId,
      );

      // Also log to console for debugging
      print(
        'Booking notification sent: $seatsBooked seats for $movieTitle at $timeSlot',
      );
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  // Fetch all bookings for vendor
  Future<List<Booking>> fetchAllBookings() async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('bookings')
          .orderBy('bookedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => Booking.fromFirestore(doc)).toList();
    } catch (e) {
      print('Error fetching all bookings: $e');
      rethrow;
    }
  }

  // Fetch all movies (helper for analytics)
  Future<List<Movie>> fetchAllMovies() async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('movies')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => Movie.fromFirestore(doc)).toList();
    } catch (e) {
      print('Error fetching all movies: $e');
      rethrow;
    }
  }

  // Fetch bookings for specific movie
  Future<List<Booking>> fetchBookingsForMovie(String movieId) async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('bookings')
          .where('movieId', isEqualTo: movieId)
          .orderBy('bookedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => Booking.fromFirestore(doc)).toList();
    } catch (e) {
      print('Error fetching movie bookings: $e');
      rethrow;
    }
  }

  // Get seat availability for vendor view
  Future<Map<String, List<int>>> getBookedSeatsForMovie(String movieId) async {
    try {
      final bookings = await fetchBookingsForMovie(movieId);
      final Map<String, List<int>> bookedSeatsByTimeSlot = {};

      for (var booking in bookings) {
        if (!bookedSeatsByTimeSlot.containsKey(booking.timeSlot)) {
          bookedSeatsByTimeSlot[booking.timeSlot] = [];
        }
        bookedSeatsByTimeSlot[booking.timeSlot]!.addAll(booking.seatNumbers);
      }

      return bookedSeatsByTimeSlot;
    } catch (e) {
      print('Error getting booked seats: $e');
      rethrow;
    }
  }

  // Fetch movie analytics with real-time updates
  void fetchMovieAnalytics() {
    _isLoadingAnalytics = true;
    notifyListeners();

    try {
      // Cancel previous subscription if any
      _analyticsSubscription?.cancel();

      // Always use the current movies list
      _setupAnalyticsListener(_movies);
    } catch (e) {
      _isLoadingAnalytics = false;
      notifyListeners();
      print('Error setting up analytics listener: $e');
    }
  }

  // Helper method to set up analytics listener
  void _setupAnalyticsListener(List<Movie> moviesList) {
    try {
      // Listen to real-time bookings for analytics updates
      _analyticsSubscription = _firebaseService.firestore
          .collection('bookings')
          .snapshots()
          .listen(
            (snapshot) {
              print(
                '📊 Real-time analytics update: ${snapshot.docs.length} bookings',
              );

              try {
                // Parse bookings from snapshot
                final allBookings = snapshot.docs.map((doc) {
                  return Booking.fromFirestore(doc);
                }).toList();

                // Use provided movies list or current cached list
                final moviesForAnalytics = moviesList.isEmpty
                    ? _movies
                    : moviesList;

                _movieAnalytics = _calculateMovieAnalytics(
                  moviesForAnalytics,
                  allBookings,
                );
                _dailyAnalytics = _calculateDailyAnalytics(allBookings);

                _isLoadingAnalytics = false;
                notifyListeners();
                print('✓ Analytics updated successfully');
              } catch (e) {
                print('Error calculating analytics: $e');
                _isLoadingAnalytics = false;
                notifyListeners();
              }
            },
            onError: (e) {
              print('Error listening to analytics: $e');
              _isLoadingAnalytics = false;
              notifyListeners();
            },
          );
    } catch (e) {
      _isLoadingAnalytics = false;
      notifyListeners();
      print('Error in _setupAnalyticsListener: $e');
    }
  }

  List<Map<String, dynamic>> _calculateMovieAnalytics(
    List<Movie> movies,
    List<Booking> bookings,
  ) {
    final List<Map<String, dynamic>> analytics = [];

    for (var movie in movies) {
      final movieBookings = bookings
          .where((b) => b.movieId == movie.id)
          .toList();
      final totalBookings = movieBookings.length;
      final totalSeatsBooked = movieBookings.fold<int>(
        0,
        (sum, booking) => sum + booking.seatNumbers.length,
      );
      final totalRevenue = movieBookings.fold<double>(
        0.0,
        (sum, booking) => sum + booking.totalPrice,
      );

      // Calculate bookings per time slot
      final Map<String, int> bookingsPerTimeSlot = {};
      for (var booking in movieBookings) {
        bookingsPerTimeSlot.update(
          booking.timeSlot,
          (value) => value + 1,
          ifAbsent: () => 1,
        );
      }

      // Calculate occupancy rate
      final totalPossibleSeats =
          movie.timeSlots.length * 47; // 47 seats per time slot
      final occupancyRate = totalPossibleSeats > 0
          ? (totalSeatsBooked / totalPossibleSeats) * 100
          : 0;

      analytics.add({
        'movieId': movie.id!,
        'movieTitle': movie.title,
        'totalBookings': totalBookings,
        'totalSeatsBooked': totalSeatsBooked,
        'totalRevenue': totalRevenue,
        'bookingsPerTimeSlot': bookingsPerTimeSlot,
        'occupancyRate': occupancyRate,
      });
    }

    return analytics;
  }

  List<Map<String, dynamic>> _calculateDailyAnalytics(List<Booking> bookings) {
    final Map<String, Map<String, dynamic>> dailyMap = {};

    for (var booking in bookings) {
      try {
        final dateKey =
            '${booking.bookedAt.year}-${booking.bookedAt.month}-${booking.bookedAt.day}';

        if (!dailyMap.containsKey(dateKey)) {
          dailyMap[dateKey] = {
            'date': DateTime(
              booking.bookedAt.year,
              booking.bookedAt.month,
              booking.bookedAt.day,
            ),
            'totalBookings': 0,
            'totalSeatsBooked': 0,
            'totalRevenue': 0.0,
          };
        }

        final existing = dailyMap[dateKey]!;
        dailyMap[dateKey] = {
          'date': existing['date'],
          'totalBookings': existing['totalBookings'] + 1,
          'totalSeatsBooked':
              existing['totalSeatsBooked'] + booking.seatNumbers.length,
          'totalRevenue': existing['totalRevenue'] + booking.totalPrice,
        };
      } catch (e) {
        print('Error processing booking for daily analytics: $e');
        continue;
      }
    }

    final result = dailyMap.values.toList();
    result.sort(
      (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime),
    );
    return result;
  }

  // Get real-time seat availability stream for vendor
  Stream<SeatAvailability> getSeatAvailabilityForVendor(
    String movieId,
    String timeSlot,
  ) {
    return getSeatAvailabilityStream(movieId, timeSlot);
  }

  // Cancel booking
  Future<void> cancelBooking(String bookingId) async {
    try {
      // Get booking details first
      final bookingDoc = await _firebaseService.firestore
          .collection('bookings')
          .doc(bookingId)
          .get();

      if (!bookingDoc.exists) {
        throw Exception('Booking not found');
      }

      final booking = Booking.fromFirestore(bookingDoc);

      // Remove seats from availability
      final availabilityRef = _firebaseService.firestore
          .collection('seat_availability')
          .doc('${booking.movieId}_${booking.timeSlot}');

      await _firebaseService.firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(availabilityRef);
        if (snapshot.exists) {
          List<int> currentBookedSeats = List<int>.from(
            snapshot.data()!['bookedSeats'] ?? [],
          );
          final updatedBookedSeats = currentBookedSeats
              .where((seat) => !booking.seatNumbers.contains(seat))
              .toList();

          transaction.set(availabilityRef, {
            'bookedSeats': updatedBookedSeats,
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      });

      // Delete booking record
      await _firebaseService.firestore
          .collection('bookings')
          .doc(bookingId)
          .delete();

      // Refresh user bookings
      if (_currentUser != null) {
        _fetchUserBookings(_currentUser!.uid); // Real-time listener
      }
    } catch (e) {
      print('Error canceling booking: $e');
      rethrow;
    }
  }

  // Reserve seats temporarily (5 minutes)
  Future<void> reserveSeats({
    required String movieId,
    required String movieTitle,
    required String timeSlot,
    required List<int> seatNumbers,
  }) async {
    if (_currentUser == null) {
      throw Exception('User must be logged in to reserve seats');
    }

    if (seatNumbers.isEmpty) {
      throw Exception('Please select at least one seat');
    }

    // Check if seats are still available
    final availabilityRef = _firebaseService.firestore
        .collection('seat_availability')
        .doc('${movieId}_$timeSlot');

    await _firebaseService.firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(availabilityRef);
      List<int> currentBookedSeats = [];
      List<int> currentReservedSeats = [];

      if (snapshot.exists) {
        currentBookedSeats = List<int>.from(
          snapshot.data()!['bookedSeats'] ?? [],
        );
        currentReservedSeats = List<int>.from(
          snapshot.data()!['reservedSeats'] ?? [],
        );
      }

      // Check for conflicts
      final conflictingSeats = seatNumbers
          .where(
            (seat) =>
                currentBookedSeats.contains(seat) ||
                currentReservedSeats.contains(seat),
          )
          .toList();

      if (conflictingSeats.isNotEmpty) {
        throw Exception(
          'Seats ${conflictingSeats.join(', ')} are no longer available. Please select different seats.',
        );
      }

      // Create reservation
      final reservation = SeatReservation(
        id: '',
        movieId: movieId,
        timeSlot: timeSlot,
        reservedSeats: seatNumbers,
        userId: _currentUser!.uid,
        userEmail: _currentUser!.email!,
        reservedAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      );

      // Add reservation
      final reservationRef = _firebaseService.firestore.collection(
        'seat_reservations',
      );
      transaction.set(reservationRef.doc(), reservation.toMap());

      // Update reserved seats in availability
      final updatedReservedSeats = [...currentReservedSeats, ...seatNumbers];
      transaction.set(availabilityRef, {
        'reservedSeats': updatedReservedSeats,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });

    // Refresh active reservations
    await _refreshActiveReservations();
  }

  // Confirm booking (convert reservation to actual booking)
  Future<void> confirmBooking({
    required String movieId,
    required String movieTitle,
    required String timeSlot,
    required List<int> seatNumbers,
  }) async {
    if (_currentUser == null) {
      throw Exception('User must be logged in to confirm booking');
    }

    _isBooking = true;
    notifyListeners();

    try {
      final availabilityRef = _firebaseService.firestore
          .collection('seat_availability')
          .doc('${movieId}_$timeSlot');

      await _firebaseService.firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(availabilityRef);
        List<int> currentBookedSeats = [];
        List<int> currentReservedSeats = [];

        if (snapshot.exists) {
          currentBookedSeats = List<int>.from(
            snapshot.data()!['bookedSeats'] ?? [],
          );
          currentReservedSeats = List<int>.from(
            snapshot.data()!['reservedSeats'] ?? [],
          );
        }

        // Verify seats are still reserved by this user
        final userReservation = await _getUserReservation(
          movieId,
          timeSlot,
          _currentUser!.uid,
        );
        if (userReservation == null || userReservation.isExpired) {
          throw Exception(
            'Your seat reservation has expired. Please select seats again.',
          );
        }

        final reservedSeats = userReservation.reservedSeats;
        final notReservedSeats = seatNumbers
            .where((seat) => !reservedSeats.contains(seat))
            .toList();
        if (notReservedSeats.isNotEmpty) {
          throw Exception(
            'Seats ${notReservedSeats.join(', ')} are not reserved by you.',
          );
        }

        // Remove from reserved and add to booked
        final updatedReservedSeats = currentReservedSeats
            .where((seat) => !seatNumbers.contains(seat))
            .toList();
        final updatedBookedSeats = [...currentBookedSeats, ...seatNumbers];

        transaction.set(availabilityRef, {
          'bookedSeats': updatedBookedSeats,
          'reservedSeats': updatedReservedSeats,
          'lastUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });

      // Create booking record
      final booking = Booking(
        movieId: movieId,
        movieTitle: movieTitle,
        timeSlot: timeSlot,
        seatNumbers: seatNumbers,
        userId: _currentUser!.uid,
        userEmail: _currentUser!.email!,
        bookedAt: DateTime.now(),
        totalPrice: seatNumbers.length * 15.0,
      );

      await _firebaseService.firestore
          .collection('bookings')
          .add(booking.toMap());

      // Remove reservation
      await _removeUserReservation(movieId, timeSlot, _currentUser!.uid);
      // Refresh data via real-time listeners
      _fetchUserBookings(_currentUser!.uid);
      await _refreshActiveReservations();

      // Send notification
      await _sendBookingNotification(
        movieTitle,
        timeSlot,
        seatNumbers.length,
        seatNumbers,
        '',
      );

      _isBooking = false;
      notifyListeners();
    } catch (e) {
      _isBooking = false;
      notifyListeners();
      rethrow;
    }
  }

  // Get user's active reservation
  Future<SeatReservation?> _getUserReservation(
    String movieId,
    String timeSlot,
    String userId,
  ) async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('seat_reservations')
          .where('movieId', isEqualTo: movieId)
          .where('timeSlot', isEqualTo: timeSlot)
          .where('userId', isEqualTo: userId)
          .get();

      if (snapshot.docs.isEmpty) return null;

      final reservation = SeatReservation.fromFirestore(snapshot.docs.first);
      return reservation.isExpired ? null : reservation;
    } catch (e) {
      return null;
    }
  }

  // Remove user reservation
  Future<void> _removeUserReservation(
    String movieId,
    String timeSlot,
    String userId,
  ) async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('seat_reservations')
          .where('movieId', isEqualTo: movieId)
          .where('timeSlot', isEqualTo: timeSlot)
          .where('userId', isEqualTo: userId)
          .get();

      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      print('Error removing reservation: $e');
    }
  }

  // Get active reservations for movie and time slot
  Future<List<SeatReservation>> _getActiveReservationsForMovie(
    String movieId,
    String timeSlot,
  ) async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('seat_reservations')
          .where('movieId', isEqualTo: movieId)
          .where('timeSlot', isEqualTo: timeSlot)
          .get();

      return snapshot.docs
          .map((doc) => SeatReservation.fromFirestore(doc))
          .where((reservation) => !reservation.isExpired)
          .toList();
    } catch (e) {
      return [];
    }
  }

  // Refresh active reservations
  Future<void> _refreshActiveReservations() async {
    if (_currentUser == null) return;

    try {
      final snapshot = await _firebaseService.firestore
          .collection('seat_reservations')
          .where('userId', isEqualTo: _currentUser!.uid)
          .get();

      _activeReservations = snapshot.docs
          .map((doc) => SeatReservation.fromFirestore(doc))
          .where((reservation) => !reservation.isExpired)
          .toList();

      notifyListeners();
    } catch (e) {
      print('Error refreshing reservations: $e');
    }
  }

  // Clean up expired reservations
  Future<void> _cleanupExpiredReservations() async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('seat_reservations')
          .get();

      final batch = _firebaseService.firestore.batch();
      int cleanedCount = 0;

      for (var doc in snapshot.docs) {
        final reservation = SeatReservation.fromFirestore(doc);
        if (reservation.isExpired) {
          // Remove from seat_availability
          final availabilityRef = _firebaseService.firestore
              .collection('seat_availability')
              .doc('${reservation.movieId}_${reservation.timeSlot}');

          final availabilityDoc = await availabilityRef.get();
          if (availabilityDoc.exists) {
            final currentReservedSeats = List<int>.from(
              availabilityDoc.data()!['reservedSeats'] ?? [],
            );
            final updatedReservedSeats = currentReservedSeats
                .where((seat) => !reservation.reservedSeats.contains(seat))
                .toList();

            batch.set(availabilityRef, {
              'reservedSeats': updatedReservedSeats,
            }, SetOptions(merge: true));
          }

          // Delete reservation
          batch.delete(doc.reference);
          cleanedCount++;
        }
      }

      if (cleanedCount > 0) {
        await batch.commit();
        print('Cleaned up $cleanedCount expired reservations');
      }
    } catch (e) {
      print('Error cleaning up reservations: $e');
    }
  }

  // ===== DEBUG METHODS =====

  /// Debug: Get all movies with detailed information
  Future<void> debugMovies() async {
    await MovieDebugService().debugMoviesCollection();
  }

  /// Debug: Fix movies missing timestamps
  Future<void> fixMovieTimestamps() async {
    await MovieDebugService().fixMoviesTimestamps();
    // Refresh movies after fixing
    await Future.delayed(const Duration(seconds: 1));
    fetchMovies(); // Real-time listener will handle updates
    notifyListeners();
  }

  /// Debug: Create a sample movie for testing
  Future<void> debugCreateSampleMovie() async {
    await MovieDebugService().createSampleMovie();
    // Refresh movies after creating
    await Future.delayed(const Duration(seconds: 1));
    fetchMovies(); // Real-time listener will handle updates
    notifyListeners();
  }

  // Cancel reservation
  Future<void> cancelReservation(String movieId, String timeSlot) async {
    if (_currentUser == null) return;

    try {
      await _removeUserReservation(movieId, timeSlot, _currentUser!.uid);
      await _refreshActiveReservations();

      // Update seat availability
      final availabilityRef = _firebaseService.firestore
          .collection('seat_availability')
          .doc('${movieId}_$timeSlot');

      final availabilityDoc = await availabilityRef.get();
      if (availabilityDoc.exists) {
        final userReservation = await _getUserReservation(
          movieId,
          timeSlot,
          _currentUser!.uid,
        );
        if (userReservation != null) {
          final currentReservedSeats = List<int>.from(
            availabilityDoc.data()!['reservedSeats'] ?? [],
          );
          final updatedReservedSeats = currentReservedSeats
              .where((seat) => !userReservation.reservedSeats.contains(seat))
              .toList();

          await availabilityRef.set({
            'reservedSeats': updatedReservedSeats,
          }, SetOptions(merge: true));
        }
      }
    } catch (e) {
      print('Error canceling reservation: $e');
      rethrow;
    }
  }

  // Load demo data when Firebase is not available
  void _loadDemoData() {
    print('📱 Loading demo data for offline mode');

    // Create demo movies
    _movies = [
      Movie(
        id: '1',
        title: 'Avengers: Endgame',
        description: 'The final battle against Thanos',
        imageUrl: '',
        timeSlots: ['10:00 AM', '1:00 PM', '4:00 PM', '7:00 PM', '10:00 PM'],
        totalSeats: 47,
        createdAt: DateTime.now(),
      ),
      Movie(
        id: '2',
        title: 'The Dark Knight',
        description: 'Batman faces the Joker',
        imageUrl: '',
        timeSlots: ['11:00 AM', '2:00 PM', '5:00 PM', '8:00 PM'],
        totalSeats: 47,
        createdAt: DateTime.now(),
      ),
      Movie(
        id: '3',
        title: 'Inception',
        description: 'A mind-bending thriller',
        imageUrl: '',
        timeSlots: ['12:00 PM', '3:00 PM', '6:00 PM', '9:00 PM'],
        totalSeats: 47,
        createdAt: DateTime.now(),
      ),
    ];

    // Create demo bookings
    _bookings = [
      Booking(
        id: '1',
        movieId: '1',
        movieTitle: 'Avengers: Endgame',
        userId: 'user1',
        userEmail: 'vendor@demo.com',
        timeSlot: '7:00 PM',
        seatNumbers: [1, 2, 3],
        totalPrice: 45.0,
        bookedAt: DateTime.now(),
      ),
      Booking(
        id: '2',
        movieId: '1',
        movieTitle: 'Avengers: Endgame',
        userId: 'user2',
        userEmail: 'customer@demo.com',
        timeSlot: '7:00 PM',
        seatNumbers: [5, 6],
        totalPrice: 30.0,
        bookedAt: DateTime.now(),
      ),
    ];

    // Create demo analytics
    _movieAnalytics = [
      {
        'movieId': '1',
        'title': 'Avengers: Endgame',
        'bookingCount': 2,
        'seatsBooked': 5,
        'revenue': 75.0,
        'occupancy': 7.1,
      },
      {
        'movieId': '2',
        'title': 'The Dark Knight',
        'bookingCount': 0,
        'seatsBooked': 0,
        'revenue': 0.0,
        'occupancy': 0.0,
      },
      {
        'movieId': '3',
        'title': 'Inception',
        'bookingCount': 0,
        'seatsBooked': 0,
        'revenue': 0.0,
        'occupancy': 0.0,
      },
    ];

    _userRole = 'vendor';
    _currentAppUser = AppUser(
      uid: 'vendor_demo',
      email: 'vendor@demo.com',
      role: 'vendor',
      createdAt: DateTime.now(),
      displayName: 'Demo Vendor',
    );

    notifyListeners();
  }
}
