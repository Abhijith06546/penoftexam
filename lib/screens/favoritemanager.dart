import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class FavoritesManager {
  static const String _favoritesKey = 'user_favorites';

  // Add course to favorites
  static Future<void> addFavorite(Map<String, dynamic> course) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> favoritesJson = prefs.getStringList(_favoritesKey) ?? [];

      // Check if already exists
      final courseId = course['title'];
      final exists = favoritesJson.any((item) {
        final Map<String, dynamic> existingCourse = json.decode(item);
        return existingCourse['title'] == courseId;
      });

      if (!exists) {
        // Add timestamp
        course['favoriteDate'] = DateTime.now().toIso8601String();
        favoritesJson.add(json.encode(course));
        await prefs.setStringList(_favoritesKey, favoritesJson);
      }
    } catch (e) {
      print('Error adding favorite: $e');
    }
  }

  // Remove course from favorites
  static Future<void> removeFavorite(String courseTitle) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> favoritesJson = prefs.getStringList(_favoritesKey) ?? [];

      favoritesJson.removeWhere((item) {
        final Map<String, dynamic> course = json.decode(item);
        return course['title'] == courseTitle;
      });

      await prefs.setStringList(_favoritesKey, favoritesJson);
    } catch (e) {
      print('Error removing favorite: $e');
    }
  }

  // Check if course is favorited
  static Future<bool> isFavorite(String courseTitle) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> favoritesJson = prefs.getStringList(_favoritesKey) ?? [];

      return favoritesJson.any((item) {
        final Map<String, dynamic> course = json.decode(item);
        return course['title'] == courseTitle;
      });
    } catch (e) {
      print('Error checking favorite: $e');
      return false;
    }
  }

  // Get all favorites
  static Future<List<Map<String, dynamic>>> getFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> favoritesJson = prefs.getStringList(_favoritesKey) ?? [];

      return favoritesJson.map((item) {
        return json.decode(item) as Map<String, dynamic>;
      }).toList();
    } catch (e) {
      print('Error getting favorites: $e');
      return [];
    }
  }

  // Clear all favorites
  static Future<void> clearAllFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_favoritesKey);
    } catch (e) {
      print('Error clearing favorites: $e');
    }
  }

  // Get favorites count
  static Future<int> getFavoritesCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> favoritesJson = prefs.getStringList(_favoritesKey) ?? [];
      return favoritesJson.length;
    } catch (e) {
      print('Error getting favorites count: $e');
      return 0;
    }
  }
}