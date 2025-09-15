// lib/screens/store_entrance_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/session_service.dart';
import '../services/auth_service.dart'; // <-- استيراد ضروري
import 'live_cart_screen.dart';

class StoreEntranceScreen extends StatefulWidget {
  const StoreEntranceScreen({super.key});

  @override
  State<StoreEntranceScreen> createState() => _StoreEntranceScreenState();
}

class _StoreEntranceScreenState extends State<StoreEntranceScreen> {
  final LocalAuthentication auth = LocalAuthentication();
  final SessionService _sessionService = SessionService();
  final AuthService _authService = AuthService(); // <-- خدمة التحقق من المستخدم
  bool _isLoading = true;
  String? _userJwtToken;

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  // تحميل توكن الدخول (JWT) عند فتح الشاشة
  Future<void> _loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userJwtToken = prefs.getString("auth_token");
      _isLoading = false;
    });
  }

  // المصادقة بالبصمة وبدء الجلسة
  Future<void> _authenticateAndStartSession() async {
    setState(() => _isLoading = true);

    // 1. المصادقة بالبصمة
    bool authenticated = false;
    try {
      authenticated = await auth.authenticate(
        localizedReason: "يرجى المصادقة لبدء التسوق",
        options: const AuthenticationOptions(stickyAuth: true),
      );
    } on PlatformException catch (e) {
      print("خطأ في المصادقة: ${e.message}");
    }

    if (!mounted || !authenticated) {
      setState(() => _isLoading = false);
      return;
    }

    // 2. التحقق من وجود وسيلة دفع
    final currentUser = await _authService.getCurrentUser();
    if (currentUser == null || currentUser.paymentToken == null) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("يرجى إضافة وسيلة دفع من ملفك الشخصي أولاً."),
          backgroundColor: Colors.red,
        ),
      );
      return; // أوقف العملية هنا
    }

    // 3. إذا كانت وسيلة الدفع موجودة، ابدأ الجلسة
    final int? sessionId = await _sessionService.startSession();

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (sessionId != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => LiveCartScreen(sessionId: sessionId)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("تعذر بدء الجلسة. قد تكون لديك جلسة نشطة بالفعل."),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("دخول المتجر")),
      body: Center(
        child: _isLoading
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      "امسح رمز QR عند البوابة، ثم أكد الدخول.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18),
                    ),
                    const SizedBox(height: 20),
                    // عرض رمز QR الخاص بالمستخدم
                    if (_userJwtToken != null)
                      Card(
                        elevation: 4,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: QrImageView(
                            data: _userJwtToken!,
                            version: QrVersions.auto,
                            size: 220.0,
                          ),
                        ),
                      )
                    else
                      const Center(
                        child: Text(
                          "لم يتم العثور على توكن الدخول. يرجى تسجيل الدخول مرة أخرى.",
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    const SizedBox(height: 40),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.fingerprint, size: 28),
                      label: const Text(
                        "تأكيد الدخول",
                        style: TextStyle(fontSize: 18),
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      onPressed: _userJwtToken != null ? _authenticateAndStartSession : null,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
