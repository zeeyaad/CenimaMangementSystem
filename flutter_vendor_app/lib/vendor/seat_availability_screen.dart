import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/movie_model.dart';
import '../models/seat_availability.dart';

class SeatAvailabilityScreen extends StatefulWidget {
  final String movieId;
  final String movieTitle;

  const SeatAvailabilityScreen({
    super.key,
    required this.movieId,
    required this.movieTitle,
  });

  @override
  State<SeatAvailabilityScreen> createState() => _SeatAvailabilityScreenState();
}

class _SeatAvailabilityScreenState extends State<SeatAvailabilityScreen> {
  String? _selectedTimeSlot;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);
    final movie = provider.movies.firstWhere((m) => m.id == widget.movieId);

    return Scaffold(
      appBar: AppBar(
        title: Text('Seats - ${widget.movieTitle}'),
        backgroundColor: Colors.blue[800],
      ),
      body: Column(
        children: [
          // Time Slot Selection
          _buildTimeSlotSelector(movie),

          const SizedBox(height: 16),

          // Seat Layout
          if (_selectedTimeSlot != null)
            Expanded(child: _buildSeatLayout(provider)),

          if (_selectedTimeSlot == null)
            Expanded(
              child: Center(
                child: Text(
                  'Select a time slot to view seat availability',
                  style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTimeSlotSelector(Movie movie) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[50],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Time Slot:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: movie.timeSlots
                .map(
                  (slot) => ChoiceChip(
                    label: Text(slot),
                    selected: _selectedTimeSlot == slot,
                    onSelected: (selected) {
                      setState(() {
                        _selectedTimeSlot = selected ? slot : null;
                      });
                    },
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSeatLayout(AppProvider provider) {
    return StreamBuilder<SeatAvailability>(
      stream: provider.getSeatAvailabilityForVendor(
        widget.movieId,
        _selectedTimeSlot!,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final seatAvailability = snapshot.data!;

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Availability Info
              _buildAvailabilityInfo(seatAvailability),

              const SizedBox(height: 20),

              // Screen Visualization
              _buildScreenVisualization(),

              const SizedBox(height: 20),

              // Seat Grid
              Expanded(child: _buildSeatGrid(seatAvailability)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAvailabilityInfo(SeatAvailability seatAvailability) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildInfoItem('Total Seats', '47', Icons.event_seat),
          _buildInfoItem(
            'Booked',
            seatAvailability.bookedSeats.length.toString(),
            Icons.event_seat,
          ),
          _buildInfoItem(
            'Available',
            seatAvailability.availableSeatsCount.toString(),
            Icons.event_seat,
          ),
          _buildInfoItem(
            'Occupancy',
            '${seatAvailability.occupancyPercentage.toStringAsFixed(1)}%',
            Icons.percent,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Colors.blue[700]),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildScreenVisualization() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 40),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.grey[800]!, Colors.grey[600]!],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'SCREEN',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          letterSpacing: 3,
        ),
      ),
    );
  }

  Widget _buildSeatGrid(SeatAvailability seatAvailability) {
    const int seatsPerRow = 7;
    const int totalSeats = 47;

    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: seatsPerRow,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
        childAspectRatio: 1.0,
      ),
      itemCount: totalSeats,
      itemBuilder: (context, index) {
        final seatNumber = index + 1;
        final isBooked = seatAvailability.bookedSeats.contains(seatNumber);

        return Container(
          decoration: BoxDecoration(
            color: isBooked ? Colors.red : Colors.green,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isBooked ? Colors.red[700]! : Colors.green[700]!,
            ),
          ),
          child: Center(
            child: Text(
              seatNumber.toString(),
              style: TextStyle(
                color: isBooked ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        );
      },
    );
  }
}
