import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkout_app1/services/auth_service.dart';
import 'package:walkout_app1/screens/signup_screen.dart';
import 'package:walkout_app1/screens/add_payment_screen.dart';
import 'package:walkout_app1/screens/purchase_history_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  CurrentUser? _currentUser;
  bool _isLoading = true;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final user = await _authService.getCurrentUser(forceRefresh: true);
      setState(() {
        _currentUser = user;
        _isLoading = false;
      });
    } catch (e) {
      print("ProfileScreen: Error fetching user data: $e");
      if (e.toString().contains("Unauthorized")) {
        await _authService.logout();
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const SignupScreen()),
          (route) => false,
        );
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "ملفي الشخصي",
          style: GoogleFonts.ibmPlexSansArabic(
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF1A237E)),
            onPressed: _fetchUserData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF50D890)),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                Text(
                  "حسابي",
                  style: Theme.of(context).textTheme.displayLarge,
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.phone, color: Color(0xFF1A237E)),
                  title: Text(
                    "رقم الجوال",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  subtitle: Text(
                    _currentUser?.phoneNumber ?? "غير متاح",
                    style: GoogleFonts.ibmPlexSansArabic(),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.credit_card, color: Color(0xFF1A237E)),
                  title: Text(
                    "طريقة الدفع",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  subtitle: Text(
                    _currentUser?.paymentToken != null && _currentUser!.paymentToken!.isNotEmpty
                        ? "مضافة" : "غير مضافة",
                    style: GoogleFonts.ibmPlexSansArabic(),
                  ),
                ),
                const SizedBox(height: 24),
                ListTile(
                  leading: const Icon(Icons.credit_card_outlined, color: Color(0xFF1A237E)),
                  title: Text(
                    "طرق الدفع",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, color: Color(0xFF1A237E)),
                  onTap: () async {
                    final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => const AddPaymentScreen()));
                    if (result == true) {
                      _fetchUserData(); // Refresh user data after adding payment
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined, color: Color(0xFF1A237E)),
                  title: Text(
                    "سجل المشتريات",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, color: Color(0xFF1A237E)),
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const PurchaseHistoryScreen()));
                  },
                ),
                const SizedBox(height: 40),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: Text(
                    "تسجيل الخروج",
                    style: GoogleFonts.ibmPlexSansArabic(
                      color: Colors.red,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () async {
                    await _authService.logout();
                    if (!mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const SignupScreen()),
                      (route) => false,
                    );
                  },
                ),
                const SizedBox(height: 32),
                Text(
                  "تجربتي الذكية",
                  style: Theme.of(context).textTheme.displayLarge,
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: Text(
                    "تفعيل إشعارات السلة الفورية",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  secondary: const Icon(Icons.notifications_active_outlined, color: Color(0xFF1A237E)),
                  value: true,
                  onChanged: (bool value) {},
                ),
                SwitchListTile(
                  title: Text(
                    "تفعيل الاهتزاز",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  secondary: const Icon(Icons.vibration, color: Color(0xFF1A237E)),
                  value: false,
                  onChanged: (bool value) {},
                ),
              ],
            ),
    );
  }
}