import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // Handle foreground messages
  void _handleForegroundMessage(RemoteMessage message) {
    print('Foreground message: ${message.notification?.title}');
    print('Message data: ${message.data}');
  }

  // Handle when app is opened from notification
  void _handleMessageOpenedApp(RemoteMessage message) {
    print('App opened from notification: ${message.data}');
  }

  // Initialize notifications
  Future<void> initialize() async {
    // Request permission
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    print('Notification permission: ${settings.authorizationStatus}');

    // Get FCM token
    String? token = await _firebaseMessaging.getToken();
    print('FCM Token: $token');

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle background and terminated messages
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
  }

  // Send booking notification to vendor
  Future<void> sendBookingNotification({
    required String movieTitle,
    required String timeSlot,
    required int seatsBooked,
    required List<int> seatNumbers,
    required String bookingId,
  }) async {
    // Log booking notification
    final sortedSeats = List<int>.from(seatNumbers)..sort();
    print('📩 Booking Notification:');
    print('  Movie: $movieTitle');
    print('  Time: $timeSlot');
    print('  Seats: ${sortedSeats.join(', ')} (Total: $seatsBooked)');
    print('  Booking ID: $bookingId');
  }

  // Get FCM token (for vendor app to register)
  Future<String?> getFCMToken() async {
    return await _firebaseMessaging.getToken();
  }

  // Subscribe to topics (if using topic-based notifications)
  Future<void> subscribeToVendorTopic() async {
    await _firebaseMessaging.subscribeToTopic('vendor_notifications');
    print('✓ Subscribed to vendor_notifications topic');
  }
}
