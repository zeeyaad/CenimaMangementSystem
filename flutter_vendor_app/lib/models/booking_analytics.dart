class BookingAnalytics {
  final String movieId;
  final String movieTitle;
  final int totalBookings;
  final int totalSeatsBooked;
  final double totalRevenue;
  final Map<String, int> bookingsPerTimeSlot;
  final double occupancyRate;

  BookingAnalytics({
    required this.movieId,
    required this.movieTitle,
    required this.totalBookings,
    required this.totalSeatsBooked,
    required this.totalRevenue,
    required this.bookingsPerTimeSlot,
    required this.occupancyRate,
  });

  factory BookingAnalytics.fromMap(Map<String, dynamic> data) {
    return BookingAnalytics(
      movieId: data['movieId'] ?? '',
      movieTitle: data['movieTitle'] ?? '',
      totalBookings: data['totalBookings'] ?? 0,
      totalSeatsBooked: data['totalSeatsBooked'] ?? 0,
      totalRevenue: (data['totalRevenue'] ?? 0).toDouble(),
      bookingsPerTimeSlot: Map<String, int>.from(data['bookingsPerTimeSlot'] ?? {}),
      occupancyRate: (data['occupancyRate'] ?? 0).toDouble(),
    );
  }

  // Calculate average seats per booking
  double get averageSeatsPerBooking {
    return totalBookings > 0 ? totalSeatsBooked / totalBookings : 0;
  }

  // Get most popular time slot
  String get mostPopularTimeSlot {
    if (bookingsPerTimeSlot.isEmpty) return 'No bookings';
    
    var sortedSlots = bookingsPerTimeSlot.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return sortedSlots.first.key;
  }

  // Get revenue per seat
  double get revenuePerSeat {
    return totalSeatsBooked > 0 ? totalRevenue / totalSeatsBooked : 0;
  }
}

class DailyAnalytics {
  final DateTime date;
  final int totalBookings;
  final int totalSeatsBooked;
  final double totalRevenue;

  DailyAnalytics({
    required this.date,
    required this.totalBookings,
    required this.totalSeatsBooked,
    required this.totalRevenue,
  });

  String get formattedDate {
    return '${date.day}/${date.month}/${date.year}';
  }
}