import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';

class BookingManagementScreen extends StatefulWidget {
  const BookingManagementScreen({super.key});

  @override
  State<BookingManagementScreen> createState() =>
      _BookingManagementScreenState();
}

class _BookingManagementScreenState extends State<BookingManagementScreen> {
  @override
  void initState() {
    super.initState();
    // Load analytics when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppProvider>(context, listen: false).fetchMovieAnalytics();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Management'),
        backgroundColor: Colors.blue[800],
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          if (provider.isLoadingAnalytics) {
            return const Center(child: CircularProgressIndicator());
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Summary Cards
                _buildSummaryCards(provider),

                const SizedBox(height: 24),

                // Analytics Title
                const Text(
                  'Movie Analytics',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 16),

                // Movies Analytics List
                Expanded(child: _buildAnalyticsList(provider)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCards(AppProvider provider) {
    final totalMovies = provider.movies.length;
    final totalBookings = provider.movieAnalytics.fold<int>(
      0,
      (sum, analytics) => sum + (analytics['totalBookings'] as int),
    );

    // Safely handle revenue (might be int or double)
    final totalRevenue = provider.movieAnalytics.fold<double>(0.0, (
      sum,
      analytics,
    ) {
      final revenue = analytics['totalRevenue'];
      final revenueDouble = revenue is int
          ? revenue.toDouble()
          : (revenue as double);
      return sum + revenueDouble;
    });

    final totalSeats = provider.movieAnalytics.fold<int>(
      0,
      (sum, analytics) => sum + (analytics['totalSeatsBooked'] as int),
    );

    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            'Movies',
            totalMovies.toString(),
            Icons.movie,
            Colors.blue,
          ),
        ),
        Expanded(
          child: _buildSummaryCard(
            'Bookings',
            totalBookings.toString(),
            Icons.book_online,
            Colors.green,
          ),
        ),
        Expanded(
          child: _buildSummaryCard(
            'Revenue',
            '\$${totalRevenue.toStringAsFixed(0)}',
            Icons.attach_money,
            Colors.orange,
          ),
        ),
        Expanded(
          child: _buildSummaryCard(
            'Seats',
            totalSeats.toString(),
            Icons.event_seat,
            Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsList(AppProvider provider) {
    if (provider.movieAnalytics.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.analytics, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No Analytics Data',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Bookings will appear here',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: provider.movieAnalytics.length,
      itemBuilder: (context, index) {
        final analytics = provider.movieAnalytics[index];
        return _buildAnalyticsCard(analytics, context);
      },
    );
  }

  Widget _buildAnalyticsCard(
    Map<String, dynamic> analytics,
    BuildContext context,
  ) {
    // Safely convert occupancyRate to double (might be int from Firebase)
    final occupancyRateValue = analytics['occupancyRate'];
    final occupancyRate = occupancyRateValue is int
        ? occupancyRateValue.toDouble()
        : (occupancyRateValue as double);

    final totalBookings = analytics['totalBookings'] as int;
    final totalSeatsBooked = analytics['totalSeatsBooked'] as int;
    final totalRevenueValue = analytics['totalRevenue'];
    final totalRevenue = totalRevenueValue is int
        ? totalRevenueValue.toDouble()
        : (totalRevenueValue as double);
    final movieTitle = analytics['movieTitle'] as String;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          // TODO: Navigate to movie bookings detail screen
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Viewing bookings for $movieTitle')),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              // Movie Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      movieTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    _buildAnalyticsRow('Bookings', totalBookings.toString()),
                    _buildAnalyticsRow(
                      'Seats Sold',
                      totalSeatsBooked.toString(),
                    ),
                    _buildAnalyticsRow(
                      'Revenue',
                      '\$${totalRevenue.toStringAsFixed(2)}',
                    ),
                    _buildAnalyticsRow(
                      'Occupancy',
                      '${occupancyRate.toStringAsFixed(1)}%',
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Progress indicator for occupancy
              Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: CircularProgressIndicator(
                          value: occupancyRate / 100,
                          strokeWidth: 8,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            occupancyRate > 70
                                ? Colors.green
                                : occupancyRate > 40
                                ? Colors.orange
                                : Colors.red,
                          ),
                        ),
                      ),
                      Text(
                        '${occupancyRate.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Full',
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyticsRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
