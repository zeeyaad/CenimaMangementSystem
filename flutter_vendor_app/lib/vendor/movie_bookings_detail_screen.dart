import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/booking_model.dart';
import 'seat_availability_screen.dart';

class MovieBookingsDetailScreen extends StatefulWidget {
  final String movieId;
  final String movieTitle;

  const MovieBookingsDetailScreen({
    super.key,
    required this.movieId,
    required this.movieTitle,
  });

  @override
  State<MovieBookingsDetailScreen> createState() =>
      _MovieBookingsDetailScreenState();
}

class _MovieBookingsDetailScreenState extends State<MovieBookingsDetailScreen> {
  List<Booking> _bookings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    try {
      final bookings = await Provider.of<AppProvider>(
        context,
        listen: false,
      ).fetchBookingsForMovie(widget.movieId);
      setState(() {
        _bookings = bookings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorDialog('Error loading bookings: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.movieTitle),
        backgroundColor: Colors.blue[800],
        actions: [
          IconButton(
            icon: const Icon(Icons.event_seat),
            onPressed: () {
              _navigateToSeatAvailability();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _bookings.isEmpty
          ? _buildEmptyState()
          : _buildBookingsList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.book_online, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'No Bookings Yet',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            'No bookings for "${widget.movieTitle}"',
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingsList() {
    return Column(
      children: [
        // Summary Card
        _buildSummaryCard(),

        const SizedBox(height: 16),

        // Bookings List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _bookings.length,
            itemBuilder: (context, index) {
              return _buildBookingCard(_bookings[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard() {
    final totalSeats = _bookings.fold(
      0,
      (sum, booking) => sum + booking.seatNumbers.length,
    );
    final totalRevenue = _bookings.fold(
      0.0,
      (sum, booking) => sum + booking.totalPrice,
    );

    // Group by time slot
    final Map<String, int> seatsPerTimeSlot = {};
    for (var booking in _bookings) {
      seatsPerTimeSlot.update(
        booking.timeSlot,
        (value) => value + booking.seatNumbers.length,
        ifAbsent: () => booking.seatNumbers.length,
      );
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Booking Summary',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryItem('Total Bookings', _bookings.length.toString()),
              _buildSummaryItem('Total Seats', totalSeats.toString()),
              _buildSummaryItem(
                'Revenue',
                '\$${totalRevenue.toStringAsFixed(2)}',
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Seats per Time Slot:',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: seatsPerTimeSlot.entries
                .map(
                  (entry) => Chip(
                    label: Text('${entry.key}: ${entry.value} seats'),
                    backgroundColor: Colors.blue[100],
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildBookingCard(Booking booking) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  booking.timeSlot,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                Text(
                  booking.formattedDate,
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Seats and user info
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seats: ${(booking.seatNumbers.toList()..sort()).join(', ')}',
                      style: const TextStyle(fontSize: 14),
                    ),
                    Text(
                      'User: ${booking.userEmail}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '\$${booking.totalPrice.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    Text(
                      '${booking.numberOfSeats} seat${booking.numberOfSeats > 1 ? 's' : ''}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToSeatAvailability() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SeatAvailabilityScreen(
          movieId: widget.movieId,
          movieTitle: widget.movieTitle,
        ),
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
