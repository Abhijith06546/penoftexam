import 'package:google_sign_in/google_sign_in.dart';
import '../services/api_service.dart';
import '../utils/token_manager.dart';

class GoogleAuthService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  static Future<Map<String, dynamic>?> signInWithGoogle() async {
    try {
      // IMPORTANT: Sign out first to force account picker
      await _googleSignIn.signOut();

      // Sign in process - this will now show account picker
      final GoogleSignInAccount? account = await _googleSignIn.signIn();

      if (account == null) {
        return {
          'success': false,
          'error': 'User cancelled login',
        };
      }

      final GoogleSignInAuthentication auth = await account.authentication;

      final String fullname = account.displayName ?? '';
      final String email = account.email;
      final String picture = account.photoUrl ?? '';

      print('Google Account: $fullname ($email)');
      print('Google Photo URL: $picture');

      try {
        // Try to create user with Google account
        final response = await ApiService.createUser(
          fullname: fullname,
          email: email,
          phone: '', // Empty phone is acceptable
          picture: picture.isNotEmpty ? picture : 'https://via.placeholder.com/150',
        );

        if (response != null && response['token'] != null) {
          await TokenManager.saveToken(response['token']);
          await TokenManager.saveEmail(email);

          if (response['userId'] != null) {
            await TokenManager.saveUserId(response['userId']);
          } else if (response['user']?['id'] != null) {
            await TokenManager.saveUserId(response['user']['id']);
          }

          return {
            'success': true,
            'user': response,
          };
        }

        return {
          'success': false,
          'error': 'Backend did not return token',
        };
      } catch (e) {
        // Check if user already exists
        if (e.toString().contains('400') || e.toString().contains('already exists')) {
          print('User already exists. This Google account was previously registered via OTP.');
          print('Please use the regular OTP login with this email: $email');

          return {
            'success': false,
            'error': 'This Google account is already registered. Please use OTP login instead.',
            'userExists': true,
            'email': email, // Include email so we can pre-fill it
          };
        }

        // Other errors
        throw e;
      }

    } catch (e) {
      print("Google Sign-In Error: $e");
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  static Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await TokenManager.clearAll();
      print('User signed out');
    } catch (error) {
      print('Sign out error: $error');
    }
  }
}