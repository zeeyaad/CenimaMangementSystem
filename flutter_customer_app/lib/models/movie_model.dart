import 'package:cloud_firestore/cloud_firestore.dart';

class Movie {
  final String? id;
  final String title;
  final String description;
  final String imageUrl;
  final List<String> timeSlots;
  final int totalSeats;
  final DateTime createdAt;

  Movie({
    this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.timeSlots,
    this.totalSeats = 47,
    required this.createdAt,
  });

  factory Movie.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Movie(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      timeSlots: List<String>.from(data['timeSlots'] ?? []),
      totalSeats: data['totalSeats'] ?? 47,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'timeSlots': timeSlots,
      'totalSeats': totalSeats,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  Movie copyWith({
    String? id,
    String? title,
    String? description,
    String? imageUrl,
    List<String>? timeSlots,
    int? totalSeats,
    DateTime? createdAt,
  }) {
    return Movie(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      timeSlots: timeSlots ?? this.timeSlots,
      totalSeats: totalSeats ?? this.totalSeats,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
