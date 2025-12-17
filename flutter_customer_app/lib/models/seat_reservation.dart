import 'package:cloud_firestore/cloud_firestore.dart';

class SeatReservation {
  final String id;
  final String movieId;
  final String timeSlot;
  final List<int> reservedSeats;
  final String userId;
  final String userEmail;
  final DateTime reservedAt;
  final DateTime expiresAt;

  SeatReservation({
    required this.id,
    required this.movieId,
    required this.timeSlot,
    required this.reservedSeats,
    required this.userId,
    required this.userEmail,
    required this.reservedAt,
    required this.expiresAt,
  });

  factory SeatReservation.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return SeatReservation(
      id: doc.id,
      movieId: data['movieId'] ?? '',
      timeSlot: data['timeSlot'] ?? '',
      reservedSeats: List<int>.from(data['reservedSeats'] ?? []),
      userId: data['userId'] ?? '',
      userEmail: data['userEmail'] ?? '',
      reservedAt: data['reservedAt'] != null
          ? (data['reservedAt'] as Timestamp).toDate()
          : DateTime.now(),
      expiresAt: data['expiresAt'] != null
          ? (data['expiresAt'] as Timestamp).toDate()
          : DateTime.now().add(const Duration(minutes: 15)),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'movieId': movieId,
      'timeSlot': timeSlot,
      'reservedSeats': reservedSeats,
      'userId': userId,
      'userEmail': userEmail,
      'reservedAt': Timestamp.fromDate(reservedAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
    };
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Duration get timeRemaining => expiresAt.difference(DateTime.now());

  String get formattedTimeRemaining {
    final remaining = timeRemaining;
    if (remaining.inSeconds <= 0) return 'Expired';
    return '${remaining.inMinutes}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';
  }
}
