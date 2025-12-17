import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String? id;
  final String movieId;
  final String movieTitle;
  final String timeSlot;
  final List<int> seatNumbers;
  final String userId;
  final String userEmail;
  final DateTime bookedAt;
  final double totalPrice;
  final String status;

  Booking({
    this.id,
    required this.movieId,
    required this.movieTitle,
    required this.timeSlot,
    required this.seatNumbers,
    required this.userId,
    required this.userEmail,
    required this.bookedAt,
    required this.totalPrice,
    this.status = 'confirmed',
  });

  factory Booking.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    // Handle missing or null bookedAt timestamp
    DateTime bookedAtTime;
    try {
      if (data['bookedAt'] != null) {
        bookedAtTime = (data['bookedAt'] as Timestamp).toDate();
      } else {
        bookedAtTime = DateTime.now();
      }
    } catch (e) {
      print('Error parsing bookedAt timestamp: $e');
      bookedAtTime = DateTime.now();
    }

    return Booking(
      id: doc.id,
      movieId: data['movieId'] ?? '',
      movieTitle: data['movieTitle'] ?? '',
      timeSlot: data['timeSlot'] ?? '',
      seatNumbers: List<int>.from(data['seatNumbers'] ?? []),
      userId: data['userId'] ?? '',
      userEmail: data['userEmail'] ?? '',
      bookedAt: bookedAtTime,
      totalPrice: (data['totalPrice'] ?? 0).toDouble(),
      status: data['status'] ?? 'confirmed',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'movieId': movieId,
      'movieTitle': movieTitle,
      'timeSlot': timeSlot,
      'seatNumbers': seatNumbers,
      'userId': userId,
      'userEmail': userEmail,
      'bookedAt': Timestamp.fromDate(bookedAt),
      'totalPrice': totalPrice,
      'status': status,
    };
  }

  double get pricePerSeat => 15.0; // Fixed price per seat

  int get numberOfSeats => seatNumbers.length;

  String get formattedDate {
    return '${bookedAt.day}/${bookedAt.month}/${bookedAt.year}';
  }

  String get formattedTime {
    return '${bookedAt.hour.toString().padLeft(2, '0')}:${bookedAt.minute.toString().padLeft(2, '0')}';
  }
}
