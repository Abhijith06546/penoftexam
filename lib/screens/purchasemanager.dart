import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class PurchaseManager {
  static const String _purchaseKey = 'purchase_history';

  // Save a new purchase
  static Future<void> addPurchase(List<Map<String, dynamic>> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Get existing purchases
      List<Map<String, dynamic>> purchases = await getPurchases();

      // Create new purchase record
      final purchase = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'date': DateTime.now().toIso8601String(),
        'items': items,
        'totalItems': items.fold<int>(0, (sum, item) => sum + (item['quantity'] as int)),
        'totalAmount': items.fold<double>(
            0,
                (sum, item) {
              String priceStr = item['price'].toString().replaceAll('\$', '').replaceAll(',', '');
              double price = double.tryParse(priceStr) ?? 0;
              return sum + (price * item['quantity']);
            }
        ),
      };

      // Add to purchases list
      purchases.insert(0, purchase); // Add to beginning (most recent first)

      // Save back to storage
      final purchasesJson = jsonEncode(purchases);
      await prefs.setString(_purchaseKey, purchasesJson);

      print('✓ Purchase saved successfully');
    } catch (e) {
      print('✗ Error saving purchase: $e');
    }
  }

  // Get all purchases
  static Future<List<Map<String, dynamic>>> getPurchases() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final purchasesJson = prefs.getString(_purchaseKey);

      if (purchasesJson == null || purchasesJson.isEmpty) {
        return [];
      }

      final List<dynamic> decoded = jsonDecode(purchasesJson);
      return decoded.cast<Map<String, dynamic>>();
    } catch (e) {
      print('✗ Error loading purchases: $e');
      return [];
    }
  }

  // Clear all purchases
  static Future<void> clearPurchases() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_purchaseKey);
      print('✓ Purchase history cleared');
    } catch (e) {
      print('✗ Error clearing purchases: $e');
    }
  }

  // Get total purchase count
  static Future<int> getTotalPurchaseCount() async {
    final purchases = await getPurchases();
    return purchases.length;
  }

  // Get total amount spent
  static Future<double> getTotalAmountSpent() async {
    final purchases = await getPurchases();
    return purchases.fold<double>(
        0,
            (sum, purchase) => sum + (purchase['totalAmount'] ?? 0.0)
    );
  }
}