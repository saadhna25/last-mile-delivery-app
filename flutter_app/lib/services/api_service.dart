import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../utils/constants.dart';

class ApiService {
  static const String _tokenKey = 'auth_token';

  // ──── Auth ────────────────────────────────────────────────────────────────

  static Future<void> saveToken(String token) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_tokenKey, token);
  }

  static Future<String?> getToken() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString(_tokenKey);
  }

  static Future<void> clearToken() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_tokenKey);
  }

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String phone,
    required String password,
    required String role,
  }) async {
    final response = await http.post(
      Uri.parse('${AppConstants.baseUrl}/auth/register'),
      headers: await _headers(),
      body: jsonEncode({'name': name, 'phone': phone, 'password': password, 'role': role}),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('${AppConstants.baseUrl}/auth/login'),
      headers: await _headers(),
      body: jsonEncode({'phone': phone, 'password': password}),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> getMe() async {
    final response = await http.get(
      Uri.parse('${AppConstants.baseUrl}/auth/me'),
      headers: await _headers(),
    );
    return _handleResponse(response);
  }

  // ──── Orders ──────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> createOrder({
    required Map<String, dynamic> pickupAddress,
    required Map<String, dynamic> dropoffAddress,
    required String itemDescription,
    required String receiverName,
    required String receiverContact,
  }) async {
    final response = await http.post(
      Uri.parse('${AppConstants.baseUrl}/orders'),
      headers: await _headers(),
      body: jsonEncode({
        'pickupAddress': pickupAddress,
        'dropoffAddress': dropoffAddress,
        'itemDescription': itemDescription,
        'receiverName': receiverName,
        'receiverContact': receiverContact,
      }),
    );
    return _handleResponse(response);
  }

  static Future<List<Order>> getOrders() async {
    final response = await http.get(
      Uri.parse('${AppConstants.baseUrl}/orders'),
      headers: await _headers(),
    );
    final data = _handleResponse(response);
    return (data['orders'] as List).map((o) => Order.fromJson(o)).toList();
  }

  static Future<Order> getOrder(String orderId) async {
    final response = await http.get(
      Uri.parse('${AppConstants.baseUrl}/orders/$orderId'),
      headers: await _headers(),
    );
    final data = _handleResponse(response);
    return Order.fromJson(data['order']);
  }

  static Future<Map<String, dynamic>> updateOrderStatus(
      String orderId, String status) async {
    final response = await http.patch(
      Uri.parse('${AppConstants.baseUrl}/orders/$orderId/status'),
      headers: await _headers(),
      body: jsonEncode({'status': status}),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>?> getOrderLocation(String orderId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}/orders/$orderId/location'),
        headers: await _headers(),
      );
      if (response.statusCode == 404) return null;
      final data = _handleResponse(response);
      return data['location'];
    } catch (_) {
      return null;
    }
  }

  static Future<List<OrderHistory>> getOrderHistory() async {
    final response = await http.get(
      Uri.parse('${AppConstants.baseUrl}/orders/history'),
      headers: await _headers(),
    );
    final data = _handleResponse(response);
    return (data['history'] as List).map((h) => OrderHistory.fromJson(h)).toList();
  }

  // ──── Drivers ─────────────────────────────────────────────────────────────

  static Future<void> updateLocation({
    required double lat,
    required double lng,
    String? orderId,
  }) async {
    await http.patch(
      Uri.parse('${AppConstants.baseUrl}/drivers/location'),
      headers: await _headers(),
      body: jsonEncode({'lat': lat, 'lng': lng, if (orderId != null) 'orderId': orderId}),
    );
  }

  static Future<Map<String, dynamic>> toggleAvailability(bool isAvailable) async {
    final response = await http.patch(
      Uri.parse('${AppConstants.baseUrl}/drivers/availability'),
      headers: await _headers(),
      body: jsonEncode({'isAvailable': isAvailable}),
    );
    return _handleResponse(response);
  }

  static Future<DriverProfile> getDriverProfile() async {
    final response = await http.get(
      Uri.parse('${AppConstants.baseUrl}/drivers/profile'),
      headers: await _headers(),
    );
    final data = _handleResponse(response);
    return DriverProfile.fromJson(data['driver']);
  }

  static Future<Order?> getDriverActiveOrder() async {
    final response = await http.get(
      Uri.parse('${AppConstants.baseUrl}/drivers/active-order'),
      headers: await _headers(),
    );
    final data = _handleResponse(response);
    return data['order'] != null ? Order.fromJson(data['order']) : null;
  }

  // ──── Helpers ─────────────────────────────────────────────────────────────

  static Map<String, dynamic> _handleResponse(http.Response response) {
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    throw ApiException(
      message: body['message'] ?? 'An error occurred',
      statusCode: response.statusCode,
    );
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException({required this.message, required this.statusCode});

  @override
  String toString() => message;
}
