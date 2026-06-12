import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart'; 
import 'register_screen.dart';
import 'home_screen.dart';
import 'notification_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final goldColor = const Color(0xFFD4AF37);
  bool _isLoading = false;
  final String _baseUrl = 'https://barbergoid.vercel.app';

  Future<void> _login() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showError('Email dan Password tidak boleh kosong');
      return;
    }

    setState(() => _isLoading = true);
    
    final String apiUrl = '$_baseUrl/api/login';

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
        body: jsonEncode({
          'email': _emailController.text,
          'password': _passwordController.text,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.headers['content-type']?.contains('application/json') ?? false) {
        final data = jsonDecode(response.body);

        if (response.statusCode == 200) {
          final prefs = await SharedPreferences.getInstance();
          final userData = data['user'];
          
          await prefs.setBool('isLoggedIn', true);
          await prefs.setInt('userId', userData['id']);
          await prefs.setString('userName', userData['name']);
          await prefs.setString('userEmail', userData['email']);
          await prefs.setString('userPhone', userData['phone'] ?? '');

          String? imageUrl = userData['image_url'];
          if (imageUrl != null) {
            imageUrl = imageUrl
                .replaceAll('localhost', 'barbergoid.vercel.app')
                .replaceAll('127.0.0.1', 'barbergoid.vercel.app')
                .replaceAll('10.190.1.123', 'barbergoid.vercel.app')
                .replaceAll('192.168.1.16', 'barbergoid.vercel.app');

            if (!imageUrl.startsWith('http')) {
               imageUrl = '$_baseUrl$imageUrl';
            }
          }
          await prefs.setString('userImage', imageUrl ?? '');
          await prefs.setInt('userImageVersion', 0);

          await NotificationService.showNotification(
            id: 1,
            title: 'Login Berhasil',
            body: 'Selamat datang kembali, ${userData['name']}!',
          );

          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const HomeScreen()),
              (route) => false,
            );
          }
        } else {
          _showError(data['message'] ?? 'Email atau Password salah');
        }
      } else {
        _showError('Server memberikan respon tidak valid (Bukan JSON).');
      }
    } catch (e) {
      _showError('Gagal terhubung ke server');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          Container(
            height: MediaQuery.of(context).size.height * 0.45,
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: NetworkImage('https://images.unsplash.com/photo-1503951914875-452162b0f3f1?q=80&w=1000'),
                fit: BoxFit.cover,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.2), 
                    Theme.of(context).scaffoldBackgroundColor
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 30),
                  Center(
                    child: Column(
                      children: [
                        Image.asset(
                          isDark ? 'assets/images/logoterang.png' : 'assets/images/logogelap.png',
                          height: 80,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'BarberGo',
                          style: TextStyle(
                            color: onSurface, 
                            fontSize: 20, 
                            fontWeight: FontWeight.bold, 
                            letterSpacing: 4
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 80),
                  Text(
                    'Selamat Datang', 
                    style: TextStyle(
                      color: onSurface, 
                      fontSize: 32, 
                      fontWeight: FontWeight.bold
                    )
                  ),
                  Text(
                    'Silakan login untuk memesan layanan', 
                    style: TextStyle(
                      color: onSurface.withOpacity(0.6), 
                      fontSize: 14
                    )
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: onSurface.withOpacity(0.1)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildTextField(
                          controller: _emailController, 
                          label: 'Email', 
                          icon: Icons.email_outlined,
                          onSurface: onSurface,
                        ),
                        const SizedBox(height: 20),
                        _buildTextField(
                          controller: _passwordController, 
                          label: 'Password', 
                          icon: Icons.lock_outline, 
                          isPassword: true,
                          onSurface: onSurface,
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: goldColor,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _isLoading 
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                              : const Text('MASUK SEKARANG', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterScreen())),
                      child: RichText(
                        text: TextSpan(
                          text: 'Belum punya akun? ',
                          style: TextStyle(color: onSurface.withOpacity(0.6)),
                          children: [
                            TextSpan(text: 'Daftar', style: TextStyle(color: goldColor, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller, 
    required String label, 
    required IconData icon, 
    required Color onSurface,
    bool isPassword = false
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      style: TextStyle(color: onSurface),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: onSurface.withOpacity(0.4), fontSize: 14),
        prefixIcon: Icon(icon, color: goldColor, size: 22),
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: onSurface.withOpacity(0.1))),
        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: goldColor)),
      ),
    );
  }
}
