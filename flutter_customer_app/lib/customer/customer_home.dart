import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/movie_model.dart';
import 'movie_details_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  List<Movie> _filteredMovies = [];

  @override
  void initState() {
    super.initState();
    // Fetch movies when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppProvider>(context, listen: false).fetchMovies();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: _buildAppBar(), body: _buildBody());
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: _isSearching ? _buildSearchField() : const Text('Cinema Booking'),
      backgroundColor: Colors.blue[800],
      actions: _buildAppBarActions(),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      autofocus: true,
      decoration: InputDecoration(
        hintText: 'Search movies...',
        hintStyle: const TextStyle(color: Colors.white70),
        border: InputBorder.none,
        suffixIcon: IconButton(
          icon: const Icon(Icons.clear, color: Colors.white),
          onPressed: () {
            setState(() {
              _searchController.clear();
              _isSearching = false;
              _filteredMovies.clear();
            });
          },
        ),
      ),
      style: const TextStyle(color: Colors.white),
      onChanged: _onSearchTextChanged,
    );
  }

  List<Widget> _buildAppBarActions() {
    if (_isSearching) {
      return [];
    }

    return [
      IconButton(
        icon: const Icon(Icons.search),
        onPressed: () {
          setState(() {
            _isSearching = true;
          });
        },
      ),
      _buildUserMenu(),
    ];
  }

  Widget _buildUserMenu() {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'logout') {
              _showLogoutDialog(context);
            } else if (value == 'profile') {
              _showProfileDialog(context, provider);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'profile',
              child: Row(
                children: [
                  Icon(Icons.person, size: 20),
                  SizedBox(width: 8),
                  Text('Profile'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout, size: 20),
                  SizedBox(width: 8),
                  Text('Logout'),
                ],
              ),
            ),
          ],
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                provider.currentUser?.email?.substring(0, 1).toUpperCase() ??
                    'U',
                style: const TextStyle(color: Colors.blue),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        final movies = _isSearching ? _filteredMovies : provider.movies;

        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (movies.isEmpty) {
          return _buildEmptyState(provider);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Header (only show when not searching)
            if (!_isSearching) _buildWelcomeHeader(provider),

            // Search Results Info (only show when searching)
            if (_isSearching) _buildSearchInfo(provider),

            // Movies List
            Expanded(child: _buildMoviesList(movies)),
          ],
        );
      },
    );
  }

  Widget _buildWelcomeHeader(AppProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Colors.blue[50],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hello, ${provider.currentUser?.email?.split('@').first ?? 'Customer'}!',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Book your favorite movies and enjoy the show!',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchInfo(AppProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Found ${_filteredMovies.length} movie${_filteredMovies.length == 1 ? '' : 's'}',
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          if (_searchController.text.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _filteredMovies.clear();
                  _isSearching = false;
                });
              },
              child: const Text('Clear'),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(AppProvider provider) {
    if (_isSearching) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No movies found',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'No results for "${_searchController.text}"',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _isSearching = false;
                  _filteredMovies.clear();
                });
              },
              child: const Text('View All Movies'),
            ),
          ],
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.movie_creation, size: 80, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'No Movies Available',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text(
            'Check back later for new movies',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              provider.fetchMovies();
            },
            child: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  Widget _buildMoviesList(List<Movie> movies) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: movies.length,
      itemBuilder: (context, index) {
        final movie = movies[index];
        return _buildMovieCard(movie, context);
      },
    );
  }

  Widget _buildMovieCard(Movie movie, BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          _navigateToMovieDetails(context, movie);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Movie Poster with Hero Animation
              Hero(
                tag: 'movie-poster-${movie.id}',
                child: Container(
                  width: 80,
                  height: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Image.network(
                    movie.imageUrl,
                    width: 80,
                    height: 120,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.movie, size: 40),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: Colors.grey[300],
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Movie Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      movie.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 8),

                    Text(
                      movie.description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 12),

                    // Time Slots
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: movie.timeSlots
                          .take(3)
                          .map(
                            (slot) => Chip(
                              label: Text(
                                slot,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                ),
                              ),
                              backgroundColor: Colors.blue[700],
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                          .toList(),
                    ),

                    if (movie.timeSlots.length > 3)
                      Text(
                        '+${movie.timeSlots.length - 3} more time slots',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                  ],
                ),
              ),

              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  void _onSearchTextChanged(String query) {
    final provider = Provider.of<AppProvider>(context, listen: false);

    if (query.isEmpty) {
      setState(() {
        _filteredMovies = provider.movies;
      });
      return;
    }

    final filtered = provider.movies.where((movie) {
      final titleLower = movie.title.toLowerCase();
      final queryLower = query.toLowerCase();
      return titleLower.contains(queryLower);
    }).toList();

    setState(() {
      _filteredMovies = filtered;
    });
  }

  void _navigateToMovieDetails(BuildContext context, Movie movie) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CustomerMovieDetailsScreen(movie: movie),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await Provider.of<AppProvider>(context, listen: false).logout();
              Navigator.pushReplacementNamed(context, '/auth');
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showProfileDialog(BuildContext context, AppProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: const Icon(Icons.email),
              title: const Text('Email'),
              subtitle: Text(provider.currentUser?.email ?? 'Not available'),
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('User ID'),
              subtitle: Text(provider.currentUser?.uid ?? 'Not available'),
            ),
            ListTile(
              leading: const Icon(Icons.verified_user),
              title: const Text('Email Verified'),
              subtitle: Text(
                provider.currentUser?.emailVerified.toString() ?? 'false',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
