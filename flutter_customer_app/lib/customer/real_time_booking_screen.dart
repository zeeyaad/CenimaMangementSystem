import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../providers/app_provider.dart';
import '../models/movie_model.dart';
import '../models/seat_availability.dart';
import '../models/seat_reservation.dart';
import 'booking_confirmation_screen.dart';

class RealTimeBookingScreen extends StatefulWidget {
  final Movie movie;
  final String timeSlot;

  const RealTimeBookingScreen({
    super.key,
    required this.movie,
    required this.timeSlot,
  });

  @override
  State<RealTimeBookingScreen> createState() => _RealTimeBookingScreenState();
}

class _RealTimeBookingScreenState extends State<RealTimeBookingScreen> {
  List<int> _selectedSeats = [];
  List<int> _userReservedSeats = [];
  SeatReservation? _userReservation;
  Timer? _reservationTimer;
  int _timeRemaining = 300; // 5 minutes in seconds
  final double _seatPrice = 15.0;

  @override
  void initState() {
    super.initState();
    _startReservationTimer();
  }

  @override
  void dispose() {
    _reservationTimer?.cancel();
    super.dispose();
  }

  void _startReservationTimer() {
    _reservationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeRemaining > 0) {
        setState(() {
          _timeRemaining--;
        });
      } else if (_userReservation != null) {
        // Reservation expired
        _handleReservationExpired();
      }
    });
  }

  void _handleReservationExpired() {
    _reservationTimer?.cancel();
    setState(() {
      _userReservation = null;
      _userReservedSeats.clear();
      _selectedSeats.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Your seat reservation has expired. Please select seats again.',
        ),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Book ${widget.movie.title}'),
        backgroundColor: Colors.blue[800],
        actions: [
          if (_userReservation != null)
            IconButton(
              icon: const Icon(Icons.timer),
              onPressed: () {
                _showReservationInfo();
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // Movie and Time Info with Reservation Timer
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
      child: Column(
        children: [
          Row(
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
                  ],
                ),
              ),
            ],
          ),

          // Reservation Timer
          if (_userReservation != null) _buildReservationTimer(),
        ],
      ),
    );
  }

  Widget _buildReservationTimer() {
    final minutes = _timeRemaining ~/ 60;
    final seconds = _timeRemaining % 60;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _timeRemaining > 60 ? Colors.orange[100] : Colors.red[100],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer,
            color: _timeRemaining > 60 ? Colors.orange : Colors.red,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            'Reserved: ${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
            style: TextStyle(
              color: _timeRemaining > 60 ? Colors.orange[800] : Colors.red[800],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _cancelReservation,
            child: Icon(
              Icons.cancel,
              color: _timeRemaining > 60 ? Colors.orange[800] : Colors.red[800],
              size: 16,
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
              // Enhanced Seat Legend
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
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        _buildLegendItem(Colors.green, 'Available'),
        _buildLegendItem(Colors.blue, 'Selected'),
        _buildLegendItem(Colors.orange, 'Reserved (You)'),
        _buildLegendItem(Colors.yellow, 'Reserved (Others)'),
        _buildLegendItem(Colors.red, 'Booked'),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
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

        // Determine seat status
        final isBooked = seatAvailability.isSeatBooked(seatNumber);
        final isReservedByOthers =
            seatAvailability.isSeatReserved(seatNumber) &&
            !_userReservedSeats.contains(seatNumber);
        final isReservedByUser = _userReservedSeats.contains(seatNumber);
        final isSelected = _selectedSeats.contains(seatNumber);
        final isAvailable =
            seatAvailability.isSeatAvailable(seatNumber) && !isReservedByOthers;

        return _buildSeat(
          seatNumber,
          isBooked,
          isReservedByOthers,
          isReservedByUser,
          isSelected,
          isAvailable,
          seatAvailability,
        );
      },
    );
  }

  Widget _buildSeat(
    int seatNumber,
    bool isBooked,
    bool isReservedByOthers,
    bool isReservedByUser,
    bool isSelected,
    bool isAvailable,
    SeatAvailability seatAvailability,
  ) {
    Color seatColor;
    VoidCallback? onTap;

    if (isBooked) {
      seatColor = Colors.red;
      onTap = null;
    } else if (isReservedByOthers) {
      seatColor = Colors.yellow;
      onTap = null;
    } else if (isReservedByUser) {
      seatColor = Colors.orange;
      onTap = () => _toggleSeatSelection(seatNumber, seatAvailability);
    } else if (isSelected) {
      seatColor = Colors.blue;
      onTap = () => _toggleSeatSelection(seatNumber, seatAvailability);
    } else if (isAvailable) {
      seatColor = Colors.green;
      onTap = () => _toggleSeatSelection(seatNumber, seatAvailability);
    } else {
      seatColor = Colors.grey;
      onTap = null;
    }

    // Mark aisle gaps
    if (seatNumber % 7 == 4) {
      return Row(
        children: [
          Expanded(child: _buildSeatWidget(seatNumber, seatColor, onTap)),
          const SizedBox(width: 12),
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
              color:
                  color == Colors.green ||
                      color == Colors.blue ||
                      color == Colors.orange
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
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInfoItem('Total', '47', Icons.event_seat),
              _buildInfoItem(
                'Available',
                seatAvailability.availableSeatsCount.toString(),
                Icons.event_seat,
              ),
              _buildInfoItem(
                'Reserved',
                seatAvailability.reservedSeats.length.toString(),
                Icons.timer,
              ),
              _buildInfoItem(
                'Booked',
                seatAvailability.bookedSeats.length.toString(),
                Icons.check_circle,
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value:
                (seatAvailability.bookedSeats.length +
                    seatAvailability.reservedSeats.length) /
                47,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(
              ((seatAvailability.bookedSeats.length +
                              seatAvailability.reservedSeats.length) /
                          47) >
                      0.80
                  ? Colors.red
                  : ((seatAvailability.bookedSeats.length +
                                seatAvailability.reservedSeats.length) /
                            47) >
                        0.40
                  ? Colors.orange
                  : Colors.green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 16, color: Colors.blue[700]),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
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
                'Selected Seats: ${_selectedSeats.isEmpty ? 'None' : (_selectedSeats.toList()..sort()).join(', ')}',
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
              if (_userReservation != null) {
                return _buildConfirmBookingButton(provider);
              } else {
                return _buildReserveSeatsButton(provider);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReserveSeatsButton(AppProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _selectedSeats.isNotEmpty && !provider.isBooking
            ? () => _reserveSeats(provider)
            : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                'Reserve Seats (5 min)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildConfirmBookingButton(AppProvider provider) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _selectedSeats.isNotEmpty && !provider.isBooking
                ? () => _confirmBooking(provider)
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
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
                    'Confirm Booking & Pay',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 40,
          child: TextButton(
            onPressed: _cancelReservation,
            child: const Text(
              'Cancel Reservation',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ),
      ],
    );
  }

  void _toggleSeatSelection(int seatNumber, SeatAvailability seatAvailability) {
    if (_userReservation != null) {
      // If user has reservation, they can only modify their reserved seats
      if (_userReservedSeats.contains(seatNumber)) {
        setState(() {
          if (_selectedSeats.contains(seatNumber)) {
            _selectedSeats.remove(seatNumber);
          } else {
            _selectedSeats.add(seatNumber);
          }
        });
      }
    } else {
      // If no reservation, select/deselect available seats
      if (seatAvailability.isSeatAvailable(seatNumber)) {
        setState(() {
          if (_selectedSeats.contains(seatNumber)) {
            _selectedSeats.remove(seatNumber);
          } else {
            _selectedSeats.add(seatNumber);
          }
        });
      }
    }
  }

  Future<void> _reserveSeats(AppProvider provider) async {
    try {
      await provider.reserveSeats(
        movieId: widget.movie.id!,
        movieTitle: widget.movie.title,
        timeSlot: widget.timeSlot,
        seatNumbers: _selectedSeats,
      );

      // Update local state
      setState(() {
        _userReservedSeats = List.from(_selectedSeats);
        _userReservation = SeatReservation(
          id: 'temp',
          movieId: widget.movie.id!,
          timeSlot: widget.timeSlot,
          reservedSeats: _selectedSeats,
          userId: provider.currentUser!.uid,
          userEmail: provider.currentUser!.email!,
          reservedAt: DateTime.now(),
          expiresAt: DateTime.now().add(const Duration(minutes: 5)),
        );
        _timeRemaining = 300; // Reset timer to 5 minutes
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Seats reserved! You have 5 minutes to complete your booking.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      _showErrorDialog('Reservation Failed', e.toString());
    }
  }

  Future<void> _confirmBooking(AppProvider provider) async {
    try {
      await provider.confirmBooking(
        movieId: widget.movie.id!,
        movieTitle: widget.movie.title,
        timeSlot: widget.timeSlot,
        seatNumbers: _selectedSeats,
      );

      // Navigate to confirmation screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => BookingConfirmationScreen(
            movie: widget.movie,
            timeSlot: widget.timeSlot,
            seatNumbers: _selectedSeats,
            totalPrice: _selectedSeats.length * _seatPrice,
          ),
        ),
      );
    } catch (e) {
      _showErrorDialog('Booking Failed', e.toString());
    }
  }

  Future<void> _cancelReservation() async {
    try {
      await Provider.of<AppProvider>(
        context,
        listen: false,
      ).cancelReservation(widget.movie.id!, widget.timeSlot);

      setState(() {
        _userReservation = null;
        _userReservedSeats.clear();
        _selectedSeats.clear();
        _timeRemaining = 300;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reservation canceled.'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      _showErrorDialog('Cancel Failed', e.toString());
    }
  }

  void _showReservationInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seat Reservation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Movie: ${widget.movie.title}'),
            Text('Time: ${widget.timeSlot}'),
            Text('Seats: ${(_userReservedSeats.toList()..sort()).join(', ')}'),
            const SizedBox(height: 16),
            const Text(
              'Your seats are temporarily reserved. Please complete your booking within the time limit.',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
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
}
