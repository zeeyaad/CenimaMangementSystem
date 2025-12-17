import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import '../providers/app_provider.dart';
import '../models/movie_model.dart';
import '../services/firebase_storage_service.dart';

class AddMovieScreen extends StatefulWidget {
  const AddMovieScreen({super.key});

  @override
  State<AddMovieScreen> createState() => _AddMovieScreenState();
}

class _AddMovieScreenState extends State<AddMovieScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _timeSlotController = TextEditingController();

  List<String> timeSlots = [];
  File? _selectedImage;
  bool _isUploading = false;
  String? _imageUrl;

  final List<String> _availableTimeSlots = [
    '10:00 AM',
    '01:00 PM',
    '04:00 PM',
    '07:00 PM',
    '10:00 PM',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Movie'),
        backgroundColor: Colors.blue[800],
      ),
      body: _isUploading ? _buildLoadingIndicator() : _buildForm(),
    );
  }

  Widget _buildLoadingIndicator() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Uploading Movie...',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Movie Image Section
            _buildImageSection(),

            const SizedBox(height: 20),

            // Movie Title
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Movie Title',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.movie),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter movie title';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Movie Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Movie Description',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter movie description';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            // Time Slots Section
            _buildTimeSlotsSection(),

            const SizedBox(height: 30),

            // Submit Button
            _buildSubmitButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Movie Poster',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          height: 200,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: _selectedImage != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    _selectedImage!,
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.movie_creation,
                      size: 50,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No image selected',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Gallery'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Camera'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTimeSlotsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Time Slots (Max 5)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),

        // Time Slot Dropdown
        DropdownButtonFormField<String>(
          value: _timeSlotController.text.isEmpty
              ? null
              : _timeSlotController.text,
          decoration: const InputDecoration(
            labelText: 'Select Time Slot',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.schedule),
          ),
          items: _availableTimeSlots.map((String time) {
            return DropdownMenuItem<String>(value: time, child: Text(time));
          }).toList(),
          onChanged: (String? newValue) {
            setState(() {
              _timeSlotController.text = newValue!;
            });
          },
        ),

        const SizedBox(height: 10),

        // Add Time Slot Button
        if (timeSlots.length < 5)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _addTimeSlot,
              icon: const Icon(Icons.add),
              label: const Text('Add Time Slot'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),

        const SizedBox(height: 10),

        // Display Selected Time Slots
        if (timeSlots.isNotEmpty) ...[
          const Text(
            'Selected Time Slots:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: timeSlots
                .map(
                  (slot) => Chip(
                    label: Text(slot),
                    deleteIcon: const Icon(Icons.close, size: 18),
                    onDeleted: () => _removeTimeSlot(slot),
                  ),
                )
                .toList(),
          ),
        ],

        if (timeSlots.isEmpty)
          Text(
            'No time slots added yet',
            style: TextStyle(
              color: Colors.grey[600],
              fontStyle: FontStyle.italic,
            ),
          ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _submitMovie,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue[800],
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: const Text(
          'Add Movie',
          style: TextStyle(fontSize: 18, color: Colors.white),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      _showErrorDialog('Error picking image: $e');
    }
  }

  void _addTimeSlot() {
    final timeSlot = _timeSlotController.text.trim();

    if (timeSlot.isEmpty) {
      _showErrorDialog('Please select a time slot');
      return;
    }

    if (timeSlots.contains(timeSlot)) {
      _showErrorDialog('This time slot is already added');
      return;
    }

    if (timeSlots.length >= 5) {
      _showErrorDialog('Maximum 5 time slots allowed');
      return;
    }

    setState(() {
      timeSlots.add(timeSlot);
      _timeSlotController.clear();
    });
  }

  void _removeTimeSlot(String slot) {
    setState(() {
      timeSlots.remove(slot);
    });
  }

  Future<void> _submitMovie() async {
    // Validate form
    if (!_formKey.currentState!.validate()) {
      _showErrorDialog('Please fill all required fields');
      return;
    }

    if (_selectedImage == null) {
      _showErrorDialog('Please select a movie image');
      return;
    }

    if (timeSlots.isEmpty) {
      _showErrorDialog('Please add at least one time slot');
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      // Upload image to Firebase Storage
      _imageUrl = await FirebaseStorageService.uploadMovieImage(
        _selectedImage!,
      );

      // Create movie object
      final movie = Movie(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        imageUrl: _imageUrl!,
        timeSlots: timeSlots,
        totalSeats: 47,
        createdAt: DateTime.now(),
      );

      // Add movie to Firestore
      await Provider.of<AppProvider>(context, listen: false).addMovie(movie);

      // Show success message
      _showSuccessDialog();
    } catch (e) {
      setState(() {
        _isUploading = false;
      });
      _showErrorDialog('Error adding movie: $e');
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Success!'),
          ],
        ),
        content: const Text('Movie added successfully!'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to vendor home
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 8),
            Text('Error'),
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

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _timeSlotController.dispose();
    super.dispose();
  }
}
