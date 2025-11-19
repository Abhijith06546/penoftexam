import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;
import 'dart:io';

class ApiService {
  static const String baseUrl = 'https://machinetest.flutter.penoft.com/api';

  // Set to true to bypass API calls for demo/testing
  static const bool bypassMode = false;

  // API 1: Send OTP
  static Future<Map<String, dynamic>> sendOtp(String email) async {
    if (bypassMode) {
      await Future.delayed(Duration(seconds: 1));
      return {'message': 'OTP sent successfully (Demo Mode)', 'success': true};
    }

    final response = await http.post(
      Uri.parse('$baseUrl/user/send-otp'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'email': email}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to send OTP: ${response.statusCode}');
    }
  }

  // API 2: Verify OTP
  static Future<Map<String, dynamic>> verifyOtp(String email, String otp) async {
    if (bypassMode) {
      await Future.delayed(Duration(seconds: 1));
      return {
        'message': 'OTP verified successfully (Demo Mode)',
        'token': 'demo_token_12345',
        'success': true
      };
    }

    final response = await http.post(
      Uri.parse('$baseUrl/user/verify-otp'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'email': email, 'otp': otp}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to verify OTP: ${response.statusCode}');
    }
  }

  // API 3: Add Fullname
  static Future<Map<String, dynamic>> addFullname(String token, String fullname) async {
    if (bypassMode) {
      await Future.delayed(Duration(seconds: 1));
      return {'message': 'Fullname added successfully (Demo Mode)', 'success': true};
    }

    final response = await http.post(
      Uri.parse('$baseUrl/user/add-fullname'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'fullname': fullname}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to add fullname: ${response.statusCode}');
    }
  }

  // API 4: Add Picture - CORRECTED VERSION
  static Future<Map<String, dynamic>> addPicture(String token, String imagePath) async {
    // BYPASS MODE for demo when backend fails
    if (bypassMode) {
      print('BYPASS MODE: Simulating picture upload...');
      await Future.delayed(Duration(seconds: 1));
      return {
        'message': 'Profile Picture updated successfully (Demo Mode)',
        'picture': 'https://via.placeholder.com/150/7C4DFF/FFFFFF?text=Profile'
      };
    }

    try {
      print('\n=== Add Picture API Debug ===');

      // CRITICAL: Clean the token - remove any whitespace/newlines
      token = token.trim();

      print('Token length: ${token.length}');
      print('Token (first 30 chars): ${token.substring(0, min(30, token.length))}...');
      print('Token (last 20 chars): ...${token.substring(max(0, token.length - 20))}');
      print('Image Path: $imagePath');

      // Verify file exists and is readable
      final file = File(imagePath);
      if (!await file.exists()) {
        print('ERROR: File does not exist at path');
        throw Exception('Image file does not exist at: $imagePath');
      }

      final fileSize = await file.length();
      print('File size: $fileSize bytes (${(fileSize / 1024).toStringAsFixed(2)} KB)');

      // Verify file is an image and determine MIME type
      final extension = imagePath.split('.').last.toLowerCase();
      print('File extension: $extension');

      // Create multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/user/add-picture'),
      );

      // CRITICAL: Add authorization header with Bearer prefix
      // DO NOT add Content-Type header - MultipartRequest handles it automatically
      request.headers['Authorization'] = 'Bearer $token';

      print('\n--- Request Details ---');
      print('Method: ${request.method}');
      print('URL: ${request.url}');
      print('Headers: ${request.headers}');

      // Add file to multipart request
      print('\n--- Adding File ---');

      // Determine the correct MIME type based on file extension
      String? contentType;
      switch (extension) {
        case 'jpg':
        case 'jpeg':
          contentType = 'image/jpeg';
          break;
        case 'png':
          contentType = 'image/png';
          break;
        case 'gif':
          contentType = 'image/gif';
          break;
        case 'webp':
          contentType = 'image/webp';
          break;
        default:
          contentType = 'image/jpeg'; // Default to jpeg
      }

      print('Setting Content-Type to: $contentType');

      var multipartFile = await http.MultipartFile.fromPath(
        'picture', // Field name must match API expectation
        imagePath,
        filename: imagePath.split('/').last,
        contentType: http.MediaType.parse(contentType),
      );

      print('Field name: ${multipartFile.field}');
      print('Filename: ${multipartFile.filename}');
      print('File length: ${multipartFile.length} bytes');
      print('Content-Type: ${multipartFile.contentType}');

      request.files.add(multipartFile);

      print('\n--- Sending Request ---');
      print('Total files attached: ${request.files.length}');

      // Send request
      var streamedResponse = await request.send();

      print('\n--- Response Received ---');
      print('Status Code: ${streamedResponse.statusCode}');
      print('Response Headers: ${streamedResponse.headers}');

      // Convert streamed response to regular response
      var response = await http.Response.fromStream(streamedResponse);

      print('Response Body: ${response.body}');
      print('=== End Debug ===\n');

      // Check response status
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        // Provide detailed error information
        String errorMsg = 'Failed to add picture: ${response.statusCode}';

        if (response.statusCode == 500) {
          errorMsg += '\nServer Error: The backend server encountered an error.';
          errorMsg += '\nThis is a backend issue, not a client issue.';
        } else if (response.statusCode == 401) {
          errorMsg += '\nUnauthorized: Token may be expired or invalid.';
        } else if (response.statusCode == 400) {
          errorMsg += '\nBad Request: ${response.body}';
        }

        errorMsg += '\nResponse: ${response.body}';

        throw Exception(errorMsg);
      }
    } catch (e) {
      print('\n!!! EXCEPTION in addPicture !!!');
      print('Error: $e');
      print('Error type: ${e.runtimeType}');
      print('Stack trace: ${StackTrace.current}');
      print('!!!!!!!!!!!!!!!!!!!!!!!!!!!!\n');
      rethrow;
    }
  }

  // Helper function for min
  static int min(int a, int b) => a < b ? a : b;

  // Helper function for max
  static int max(int a, int b) => a > b ? a : b;

  // API 5: Create User (Google Sign-In)
  static Future<Map<String, dynamic>> createUser({
    required String fullname,
    required String email,
    required String phone,
    required String picture,
  }) async {
    if (bypassMode) {
      await Future.delayed(Duration(seconds: 1));
      return {
        'message': 'User created successfully (Demo Mode)',
        'token': 'demo_token_12345',
        'success': true
      };
    }

    final response = await http.post(
      Uri.parse('$baseUrl/user/create-user'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'fullname': fullname,
        'email': email,
        'phone': phone,
        'picture': picture,
      }),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create user: ${response.statusCode}');
    }
  }

  // API 6: Get User
  static Future<Map<String, dynamic>> getUser(String token) async {
    if (bypassMode) {
      await Future.delayed(Duration(seconds: 1));
      return {
        'user': {
          'id': 1,
          'fullname': 'Demo User',
          'email': 'demo@example.com',
          'phone': '+1234567890',
          'picture': 'https://via.placeholder.com/150/7C4DFF/FFFFFF?text=Demo'
        }
      };
    }

    final response = await http.get(
      Uri.parse('$baseUrl/user/get-user'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get user: ${response.statusCode}');
    }
  }

  // API 7: Get Subjects
  static Future<Map<String, dynamic>> getSubjects(String token) async {
    if (bypassMode) {
      await Future.delayed(Duration(seconds: 1));
      return {
        'data': [
          {
            'subject': 'Mathematics',
            'main-color': '#FF6B6B',
            'gradient-color': '#FF8E53'
          },
          {
            'subject': 'Physics',
            'main-color': '#4ECDC4',
            'gradient-color': '#44A08D'
          },
        ]
      };
    }

    final response = await http.get(
      Uri.parse('$baseUrl/data/subjects'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get subjects: ${response.statusCode}');
    }
  }

  // API 8: Get Banner
  static Future<Map<String, dynamic>> getBanner(String token) async {
    if (bypassMode) {
      await Future.delayed(Duration(seconds: 1));
      return {
        'data': 'https://via.placeholder.com/400x160/7C4DFF/FFFFFF?text=Banner'
      };
    }

    final response = await http.get(
      Uri.parse('$baseUrl/data/banner'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get banner: ${response.statusCode}');
    }
  }

  // API 9: Get Courses
  static Future<Map<String, dynamic>> getCourses(String token) async {
    if (bypassMode) {
      await Future.delayed(Duration(seconds: 1));
      return {
        'data': [
          {
            'title': 'Demo Course',
            'author': 'Demo Author',
            'duration': '2 hr',
            'price': '\$19.99',
            'originalPrice': '\$29.99',
            'rating': 4.5,
            'reviews': 100,
            'tag': 'Popular',
            'image': ''
          }
        ]
      };
    }

    final response = await http.get(
      Uri.parse('$baseUrl/data/courses'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get courses: ${response.statusCode}');
    }
  }

  // API 10: Get Materials
  static Future<Map<String, dynamic>> getMaterials(String token) async {
    if (bypassMode) {
      await Future.delayed(Duration(seconds: 1));
      return {
        'data': [
          {
            'title': 'Demo Material',
            'brand': 'Demo Brand',
            'price': '\$9.99',
            'originalPrice': '\$14.99',
            'rating': 4.0,
            'reviews': 50,
            'tag': 'New',
            'image': ''
          }
        ]
      };
    }

    final response = await http.get(
      Uri.parse('$baseUrl/data/materials'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get materials: ${response.statusCode}');
    }
  }

  // API 11: Get User Profile (additional endpoint if exists)
  static Future<Map<String, dynamic>> getUserProfile(String token) async {
    if (bypassMode) {
      await Future.delayed(Duration(seconds: 1));
      return {
        'user': {
          'id': 1,
          'fullname': 'Demo User',
          'email': 'demo@example.com',
          'phone': '+1234567890',
          'picture': 'https://via.placeholder.com/150/7C4DFF/FFFFFF?text=Demo'
        }
      };
    }

    final response = await http.get(
      Uri.parse('$baseUrl/user/profile'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get user profile: ${response.statusCode}');
    }
  }
}