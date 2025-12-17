import 'package:cloud_firestore/cloud_firestore.dart';

class MovieDebugService {
  static final MovieDebugService _instance = MovieDebugService._internal();
  factory MovieDebugService() => _instance;
  MovieDebugService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Debug function to log all movies and their structure
  Future<void> debugMoviesCollection() async {
    try {
      print('\n===== MOVIE COLLECTION DEBUG =====');

      // Check if collection exists
      final snapshot = await _firestore.collection('movies').get();

      print('✓ Total movies found: ${snapshot.docs.length}');

      if (snapshot.docs.isEmpty) {
        print('⚠ No movies in collection');
        return;
      }

      // List all movies with their fields
      for (int i = 0; i < snapshot.docs.length; i++) {
        final doc = snapshot.docs[i];
        final data = doc.data();

        print('\n--- Movie ${i + 1} (ID: ${doc.id}) ---');
        print('  title: ${data['title'] ?? '❌ MISSING'}');
        print(
          '  description: ${data['description'] != null ? '✓ Present' : '❌ MISSING'}',
        );
        print('  imageUrl: ${data['imageUrl'] ?? '❌ MISSING'}');
        print(
          '  timeSlots: ${data['timeSlots'] != null ? '✓ ${(data['timeSlots'] as List).length} slots' : '❌ MISSING'}',
        );
        print('  totalSeats: ${data['totalSeats'] ?? '❌ MISSING'}');

        // Check for createdAt - this is critical for fetchMovies()
        if (data['createdAt'] != null) {
          try {
            final date = (data['createdAt'] as Timestamp).toDate();
            print('  createdAt: ✓ $date');
          } catch (e) {
            print('  createdAt: ⚠ Present but error parsing: $e');
          }
        } else {
          print(
            '  createdAt: ❌ MISSING (fetchMovies() will fail ordering by this!)',
          );
        }

        // List all fields
        print('  All fields: ${data.keys.toList()}');
      }

      print('\n===== DIAGNOSTICS =====');

      // Check for movies missing createdAt
      final moviesWithoutTimestamp = snapshot.docs
          .where((doc) => (doc.data() as Map).containsKey('createdAt') == false)
          .length;

      if (moviesWithoutTimestamp > 0) {
        print('⚠ $moviesWithoutTimestamp movies missing createdAt timestamp!');
        print('   → These movies will cause fetchMovies() query to fail');
        print('   → Solution: Call fixMoviesTimestamps() to add timestamps');
      } else {
        print('✓ All movies have createdAt timestamp');
      }

      print('===== END DEBUG =====\n');
    } catch (e) {
      print('Error debugging movies: $e');
    }
  }

  /// Fix movies missing createdAt timestamp
  /// Adds server timestamp to all movies that don't have it
  Future<void> fixMoviesTimestamps() async {
    try {
      print('\n===== FIXING MOVIE TIMESTAMPS =====');

      final snapshot = await _firestore.collection('movies').get();
      int fixed = 0;

      final batch = _firestore.batch();

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map;

        if (!data.containsKey('createdAt') || data['createdAt'] == null) {
          print('Fixing ${data['title'] ?? 'Unknown movie'} (ID: ${doc.id})');
          batch.update(doc.reference, {
            'createdAt': FieldValue.serverTimestamp(),
          });
          fixed++;
        }
      }

      if (fixed > 0) {
        await batch.commit();
        print('✓ Fixed $fixed movies with timestamp');
      } else {
        print('✓ No movies needed fixing');
      }

      print('===== END FIX =====\n');
    } catch (e) {
      print('Error fixing timestamps: $e');
    }
  }

  /// Get all movies directly (bypasses provider logic)
  Future<List<Map<String, dynamic>>> getAllMoviesRaw() async {
    try {
      final snapshot = await _firestore
          .collection('movies')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        return {...doc.data(), 'id': doc.id};
      }).toList();
    } catch (e) {
      print('Error getting movies: $e');
      // Fallback: get without ordering
      print('Attempting fallback query without orderBy...');
      try {
        final snapshot = await _firestore.collection('movies').get();
        return snapshot.docs.map((doc) {
          return {...doc.data(), 'id': doc.id};
        }).toList();
      } catch (e2) {
        print('Fallback also failed: $e2');
        return [];
      }
    }
  }

  /// List all available fields across all movies
  Future<void> listAllMovieFields() async {
    try {
      final snapshot = await _firestore.collection('movies').get();

      final allFields = <String>{};
      for (final doc in snapshot.docs) {
        allFields.addAll((doc.data() as Map).keys.cast<String>());
      }

      print('\n===== ALL MOVIE FIELDS =====');
      for (final field in allFields.toList()..sort()) {
        print('  - $field');
      }
      print('===== END FIELDS =====\n');
    } catch (e) {
      print('Error listing fields: $e');
    }
  }

  /// Create a sample movie for testing
  Future<String?> createSampleMovie() async {
    try {
      print('Creating sample movie...');

      final movieData = {
        'title': 'Test Movie - ${DateTime.now().millisecondsSinceEpoch}',
        'description': 'This is a test movie created by debug service',
        'imageUrl': 'https://via.placeholder.com/300x400?text=Test+Movie',
        'timeSlots': ['04:00 PM', '07:00 PM', '10:00 PM'],
        'totalSeats': 47,
        'createdAt': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore.collection('movies').add(movieData);
      print('✓ Created sample movie with ID: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      print('Error creating sample movie: $e');
      return null;
    }
  }
}
