import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'add_movie_screen.dart';
import 'movie_details_screen.dart';
import 'booking_management_screen.dart';

class VendorHomeScreen extends StatefulWidget {
  const VendorHomeScreen({super.key});

  @override
  State<VendorHomeScreen> createState() => _VendorHomeScreenState();
}

class _VendorHomeScreenState extends State<VendorHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Start real-time listener
      Provider.of<AppProvider>(context, listen: false).fetchMovies();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor - Manage Movies'),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BookingManagementScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading movies...'),
                ],
              ),
            );
          }

          if (provider.movies.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.movie, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No movies yet. Add one!'),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: provider.movies.length,
            itemBuilder: (context, index) {
              final movie = provider.movies[index];
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  leading: movie.imageUrl.isEmpty
                      ? const Icon(Icons.movie, size: 50)
                      : Image.network(
                          movie.imageUrl,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(Icons.movie, size: 50);
                          },
                        ),
                  title: Text(movie.title),
                  subtitle: Text(movie.description),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MovieDetailsScreen(movie: movie),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          print('FAB clicked - navigating to AddMovieScreen');
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddMovieScreen()),
          ).then((result) {
            print('Returned from AddMovieScreen');
            // Refresh movies when returning from add movie screen
            Provider.of<AppProvider>(context, listen: false).fetchMovies();
          });
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
