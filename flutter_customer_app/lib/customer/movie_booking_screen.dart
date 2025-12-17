import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:collection/collection.dart';
import '../providers/app_provider.dart';
import '../models/movie_model.dart';
import '../models/seat_availability.dart';

class MovieBookingScreen extends StatefulWidget {
  final Movie movie;
  final String timeSlot;

  const MovieBookingScreen({
    super.key,
    required this.movie,
    required this.timeSlot,
  });

  @override
  State<MovieBookingScreen> createState() => _MovieBookingScreenState();
}

class _MovieBookingScreenState extends State<MovieBookingScreen> {
  List<int> _selectedSeats = [];
  final double _seatPrice = 15.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Book ${widget.movie.title}'),
        backgroundColor: Colors.blue[800],
      ),
      body: Column(
        children: [
          // Movie and Time Info
          _buildMovieInfoHeader(),

          // Screen Visualization
          _buildScreenVisualization(),

          // Seat Layout
          Expanded(child: _buildSeatLayout()),

          // Booking Summary and Action
          _buildBookingSummary(),
        ],
      ),
    );
  }

  Widget _buildMovieInfoHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.blue[50],
      child: Row(
        children: [
          // Movie Poster
          Container(
            width: 60,
            height: 80,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              image: DecorationImage(
                image: NetworkImage(widget.movie.imageUrl),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.movie.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  widget.timeSlot,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.blue[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cinema Hall 1',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScreenVisualization() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20, horizontal: 40),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.grey[800]!, Colors.grey[600]!],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'SCREEN',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
          letterSpacing: 4,
        ),
      ),
    );
  }

  Widget _buildSeatLayout() {
    return StreamBuilder<SeatAvailability>(
      stream: Provider.of<AppProvider>(
        context,
        listen: false,
      ).getSeatAvailabilityStream(widget.movie.id!, widget.timeSlot),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error loading seats: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final seatAvailability = snapshot.data!;

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Seat Legend
              _buildSeatLegend(),

              const SizedBox(height: 20),

              // Seat Grid
              Expanded(child: _buildSeatGrid(seatAvailability)),

              // Availability Info
              _buildAvailabilityInfo(seatAvailability),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSeatLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildLegendItem(Colors.green, 'Available'),
        _buildLegendItem(Colors.blue, 'Selected'),
        _buildLegendItem(Colors.red, 'Booked'),
        _buildLegendItem(Colors.grey, 'Unavailable'),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildSeatGrid(SeatAvailability seatAvailability) {
    const int seatsPerRow = 7;

    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: seatsPerRow,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.2,
      ),
      itemCount: 47, // Exactly 47 seats as required
      itemBuilder: (context, index) {
        final seatNumber = index + 1;
        final isAvailable = seatAvailability.isSeatAvailable(seatNumber);
        final isSelected = _selectedSeats.contains(seatNumber);

        // Skip the last 2 seats to get exactly 47
        if (seatNumber > 47) return const SizedBox.shrink();

        return _buildSeat(
          seatNumber,
          isAvailable,
          isSelected,
          seatAvailability,
        );
      },
    );
  }

  Widget _buildSeat(
    int seatNumber,
    bool isAvailable,
    bool isSelected,
    SeatAvailability seatAvailability,
  ) {
    Color seatColor;
    VoidCallback? onTap;

    if (isAvailable) {
      seatColor = isSelected ? Colors.blue : Colors.green;
      onTap = () => _toggleSeatSelection(seatNumber, seatAvailability);
    } else {
      seatColor = Colors.red;
      onTap = null;
    }

    // Mark aisle gaps
    if (seatNumber % 7 == 4) {
      return Row(
        children: [
          Expanded(child: _buildSeatWidget(seatNumber, seatColor, onTap)),
          const SizedBox(width: 16), // Aisle gap
        ],
      );
    }

    return _buildSeatWidget(seatNumber, seatColor, onTap);
  }

  Widget _buildSeatWidget(int seatNumber, Color color, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            seatNumber.toString(),
            style: TextStyle(
              color: color == Colors.green || color == Colors.blue
                  ? Colors.white
                  : Colors.black54,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvailabilityInfo(SeatAvailability seatAvailability) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Available: ${seatAvailability.availableSeatsCount}/47',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(
            'Occupancy: ${seatAvailability.occupancyPercentage.toStringAsFixed(1)}%',
            style: TextStyle(
              color: seatAvailability.occupancyPercentage > 80
                  ? Colors.red
                  : Colors.green,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingSummary() {
    final totalPrice = _selectedSeats.length * _seatPrice;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Selected Seats: ${_selectedSeats.isEmpty ? 'None' : _selectedSeats.sorted((a, b) => a.compareTo(b)).join(', ')}',
                style: const TextStyle(fontSize: 16),
              ),
              Text(
                'Total: \$${totalPrice.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Consumer<AppProvider>(
            builder: (context, provider, child) {
              return SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _selectedSeats.isNotEmpty && !provider.isBooking
                      ? () => _confirmBooking(provider)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[800],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: provider.isBooking
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Text(
                          'Confirm Booking',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _toggleSeatSelection(int seatNumber, SeatAvailability seatAvailability) {
    setState(() {
      if (_selectedSeats.contains(seatNumber)) {
        _selectedSeats.remove(seatNumber);
      } else {
        if (seatAvailability.isSeatAvailable(seatNumber)) {
          _selectedSeats.add(seatNumber);
        }
      }
    });
  }

  Future<void> _confirmBooking(AppProvider provider) async {
    try {
      await provider.bookSeats(
        movieId: widget.movie.id!,
        movieTitle: widget.movie.title,
        timeSlot: widget.timeSlot,
        seatNumbers: _selectedSeats,
      );

      // Navigate to confirmation screen
      // TODO: Create BookingConfirmationScreen
      _showSuccessDialog(
        'Success',
        'Booking confirmed! Your seats have been reserved.',
      );
    } catch (e) {
      _showErrorDialog('Booking Failed', e.toString());
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.error, color: Colors.red),
            const SizedBox(width: 8),
            Text(title),
          ],
        ),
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

  void _showSuccessDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green),
            const SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
