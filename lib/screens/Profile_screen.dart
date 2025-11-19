import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'success_screen.dart';
import '../services/api_service.dart';
import '../utils/token_manager.dart';

class ProfileScreen extends StatefulWidget {
  final String fullName;

  const ProfileScreen({
    Key? key,
    required this.fullName,
  }) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  File? _imageFile;
  bool _isLoading = false;
  String _email = ''; // Will load from SharedPreferences
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadEmail(); // Load email from SharedPreferences
  }

  // SIMPLE: Just get email from TokenManager!
  Future<void> _loadEmail() async {
    final email = await TokenManager.getEmail();
    setState(() {
      _email = email ?? 'No email found';
    });
  }

  void _onImagePicker() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image selected successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      print('Error picking image: $e');
      _showError('Failed to pick image');
    }
  }

  void _onContinue() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final token = await TokenManager.getToken();
      print('\n=== PROFILE SCREEN: Starting Continue ===');
      print('Token retrieved: ${token != null ? "Yes" : "No"}');

      if (token != null) {
        print('Token (first 30 chars): ${token.substring(0, 30)}...');
        print('Token length: ${token.length}');
      }

      if (token == null) {
        _showError('Session expired. Please login again.');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      bool uploadSuccess = false;
      String? pictureUrl;

      // Upload picture only if selected
      if (_imageFile != null) {
        print('Image file selected: ${_imageFile!.path}');
        print('Attempting to upload picture...');

        try {
          final response = await ApiService.addPicture(token, _imageFile!.path);
          print('✓ Upload successful!');
          print('Response: $response');

          uploadSuccess = true;
          pictureUrl = response['picture'];

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(response['message'] ?? 'Picture uploaded successfully'),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 2),
              ),
            );
          }
        } catch (e) {
          print('\n✗ UPLOAD FAILED');
          print('Error: $e');
          print('Error type: ${e.runtimeType}');

          uploadSuccess = false;

          if (mounted) {
            String errorMessage = 'Picture upload failed';

            if (e.toString().contains('500')) {
              errorMessage = 'Server error: Backend cannot process picture upload';
            } else if (e.toString().contains('401')) {
              errorMessage = 'Session expired. Please login again';
            } else if (e.toString().contains('400')) {
              errorMessage = 'Invalid image format';
            }

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMessage),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 3),
                action: SnackBarAction(
                  label: 'Continue Anyway',
                  textColor: Colors.white,
                  onPressed: () {},
                ),
              ),
            );
          }
        }
      } else {
        print('No image selected, skipping upload');
      }

      await Future.delayed(const Duration(milliseconds: 800));

      print('Navigating to success screen...');
      print('Upload was successful: $uploadSuccess');
      print('=== End Profile Screen Continue ===\n');

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const SuccessScreen(),
          ),
        );
      }
    } catch (e) {
      print('\n!!! UNEXPECTED ERROR in _onContinue !!!');
      print('Error: $e');
      print('Error type: ${e.runtimeType}');

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        _showError('An unexpected error occurred. Please try again.');
      }
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(
                        Icons.arrow_back_ios,
                        size: 16,
                        color: Colors.black,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Back',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Your Profile',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'If needed you can change the details by clicking on them',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 30),
                const Text(
                  'Profile Picture',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    GestureDetector(
                      onTap: _isLoading ? null : _onImagePicker,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: _imageFile != null
                              ? Border.all(
                            color: const Color(0xFF7C4DFF),
                            width: 3,
                          )
                              : null,
                        ),
                        child: _imageFile != null
                            ? ClipOval(
                          child: Image.file(
                            _imageFile!,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                          ),
                        )
                            : Image.asset(
                          'images/circlepl.png',
                          width: 80,
                          height: 80,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF7C4DFF),
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                size: 30,
                                color: Color(0xFF7C4DFF),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    if (_imageFile != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: TextButton.icon(
                          onPressed: _isLoading
                              ? null
                              : () {
                            setState(() {
                              _imageFile = null;
                            });
                          },
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Remove'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 30),

                // Full Name Field
                const Text(
                  'Full name',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    widget.fullName,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Mail Id Field - LOADS FROM SHAREDPREFERENCES!
                const Text(
                  'Mail Id',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _email, // LOADED FROM SHAREDPREFERENCES!
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.grey[600],
                        size: 20,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _onContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C4DFF),
                      disabledBackgroundColor: Colors.grey[300],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : const Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}