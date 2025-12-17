import 'seat_reservation.dart';

class SeatAvailability {
  final String movieId;
  final String timeSlot;
  final List<int> bookedSeats;
  final List<int> reservedSeats;
  final int totalSeats;

  SeatAvailability({
    required this.movieId,
    required this.timeSlot,
    required this.bookedSeats,
    required this.reservedSeats,
    this.totalSeats = 47,
  });

  factory SeatAvailability.fromFirestore(Map<String, dynamic> data) {
    return SeatAvailability(
      movieId: data['movieId'] ?? '',
      timeSlot: data['timeSlot'] ?? '',
      bookedSeats: List<int>.from(data['bookedSeats'] ?? []),
      reservedSeats: List<int>.from(data['reservedSeats'] ?? []),
      totalSeats: data['totalSeats'] ?? 47,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'movieId': movieId,
      'timeSlot': timeSlot,
      'bookedSeats': bookedSeats,
      'reservedSeats': reservedSeats,
      'totalSeats': totalSeats,
    };
  }

  List<int> get availableSeats {
    final allOccupiedSeats = [...bookedSeats, ...reservedSeats];
    return List.generate(
      totalSeats,
      (index) => index + 1,
    ).where((seatNumber) => !allOccupiedSeats.contains(seatNumber)).toList();
  }

  int get availableSeatsCount => availableSeats.length;

  bool isSeatAvailable(int seatNumber) {
    final allOccupiedSeats = [...bookedSeats, ...reservedSeats];
    return !allOccupiedSeats.contains(seatNumber);
  }

  bool isSeatReserved(int seatNumber) {
    return reservedSeats.contains(seatNumber);
  }

  bool isSeatBooked(int seatNumber) {
    return bookedSeats.contains(seatNumber);
  }

  double get occupancyPercentage {
    return (bookedSeats.length / totalSeats) * 100;
  }

  double get reservedPercentage {
    return (reservedSeats.length / totalSeats) * 100;
  }

  // Get seats reserved by current user
  List<int> getSeatsReservedByUser(
    String userId,
    List<SeatReservation> reservations,
  ) {
    final userReservation = reservations.firstWhere(
      (res) => res.userId == userId && !res.isExpired,
      orElse: () => SeatReservation(
        id: '',
        movieId: '',
        timeSlot: '',
        reservedSeats: [],
        userId: '',
        userEmail: '',
        reservedAt: DateTime.now(),
        expiresAt: DateTime.now(),
      ),
    );
    return userReservation.reservedSeats;
  }
}
