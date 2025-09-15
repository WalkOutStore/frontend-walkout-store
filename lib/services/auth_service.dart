// lib/services/auth_service.dart
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_config.dart';

class CurrentUser {
  final int id;
  final String phoneNumber;
  final String? paymentToken;

  CurrentUser({required this.id, required this.phoneNumber, this.paymentToken});

  factory CurrentUser.fromJson(Map<String, dynamic> json) {
    return CurrentUser(
      id: json['id'],
      phoneNumber: json['phone_number'],
      paymentToken: json['payment_token'],
    );
  }
}

class AuthService {
  CurrentUser? _currentUserCache;

  Future<bool> registerUser(String phoneNumber) async {
    final url = Uri.parse("${AppConfig.baseUrl}/auth/register");
    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: json.encode({"phone_number": phoneNumber}),
      );
      if (response.statusCode == 201 || response.statusCode == 409) {
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<String?> verifyOtp(String phoneNumber, String otp) async {
    final url = Uri.parse("${AppConfig.baseUrl}/auth/verify");
    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: json.encode({"phone_number": phoneNumber, "otp_code": otp}),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final String token = data["access_token"];
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString("auth_token", token);
        _currentUserCache = null; // Clear cache on new login
        return token;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("auth_token");
    _currentUserCache = null; // Clear cache on logout
  }

  Future<CurrentUser?> getCurrentUser({bool forceRefresh = false}) async {
    if (_currentUserCache != null && !forceRefresh) {
      return _currentUserCache;
    }

    final prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString("auth_token");
    if (token == null) return null;

    final url = Uri.parse("${AppConfig.baseUrl}/users/me");
    try {
      final response = await http.get(
        url,
        headers: {"Authorization": "Bearer $token"},
      );
      if (response.statusCode == 200) {
        _currentUserCache = CurrentUser.fromJson(json.decode(response.body));
        return _currentUserCache;
      }
      if (response.statusCode == 401) {
        await prefs.remove("auth_token");
        _currentUserCache = null; // Clear cache on unauthorized
        throw Exception("Unauthorized: Token expired or invalid.");
      }
      return null;
    } catch (e) {
      _currentUserCache = null; // Clear cache on error
      rethrow; // Re-throw the exception to be caught by calling function
    }
  }

  
  Future<bool> updatePaymentToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    final String? authToken = prefs.getString('auth_token');
    if (authToken == null) return false;

    final url = Uri.parse('${AppConfig.baseUrl}/users/me/payment-token');
    try {
      final response = await http.patch(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: json.encode({'payment_token': token}),
      );
      if (response.statusCode == 200) {
        // After successful update, refresh the current user data
        // This ensures HomeScreen gets the updated paymentToken status
        _currentUserCache = await getCurrentUser(forceRefresh: true);
        return true;
      } else {
        print("Failed to update payment token. Status: ${response.statusCode}, Body: ${response.body}");
        return false;
      }
    } catch (e) {
      print("Error updating payment token: $e");
      return false;
    }
  }
}
