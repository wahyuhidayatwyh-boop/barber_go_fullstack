import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'notification_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final goldColor = const Color(0xFFD4AF37);
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    const String apiUrl = 'https://barbergoid.vercel.app/api/register';

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
        body: jsonEncode({
          'name': _nameController.text,
          'email': _emailController.text,
          'phone': _phoneController.text,
          'password': _passwordController.text,
          'password_confirmation': _confirmPasswordController.text,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.headers['content-type']?.contains('application/json') ?? false) {
        final data = jsonDecode(response.body);

        if (response.statusCode == 201 || response.statusCode == 200) {
          await NotificationService.showNotification(
            id: 2,
            title: 'Registrasi Berhasil',
            body: 'Halo ${_nameController.text}, akun Anda siap digunakan!',
          );

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Registrasi Berhasil! Silakan Login'), 
                backgroundColor: Colors.green
              ),
            );
            Navigator.pop(context);
          }
        } else {
          _showError(data['message'] ?? 'Gagal mendaftar. Periksa kembali data Anda.');
        }
      } else {
        _showError('Gagal terhubung ke API. Server mengirim respon non-JSON.');
      }
    } catch (e) {
      _showError('Koneksi Gagal. Pastikan internet aktif.');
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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: onSurface),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Container(
            height: MediaQuery.of(context).size.height * 0.35,
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: NetworkImage('https://images.unsplash.com/photo-1585747860715-2ba37e788b70?q=80&w=1000'),
                fit: BoxFit.cover,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(0.3), Theme.of(context).scaffoldBackgroundColor],
                ),
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Image.asset(
                    isDark ? 'assets/images/logoterang.png' : 'assets/images/logogelap.png',
                    height: 80,
                  ),
                  Text(
                    'BarberGo',
                    style: TextStyle(
                      color: onSurface, 
                      fontSize: 22, 
                      fontWeight: FontWeight.bold, 
                      letterSpacing: 4
                    ),
                  ),
                  const SizedBox(height: 30),

                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: onSurface.withOpacity(0.1)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          Text(
                            'DAFTAR AKUN',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: onSurface),
                          ),
                          const SizedBox(height: 25),
                          
                          _buildTextField(
                            controller: _nameController, 
                            label: 'Nama Lengkap', 
                            icon: Icons.person_outline,
                            onSurface: onSurface,
                            validator: (v) => v!.isEmpty ? 'Nama wajib diisi' : null,
                          ),
                          const SizedBox(height: 16),
                          
                          _buildTextField(
                            controller: _emailController, 
                            label: 'Email', 
                            icon: Icons.email_outlined,
                            onSurface: onSurface,
                            validator: (v) => !v!.contains('@') ? 'Email tidak valid' : null,
                          ),
                          const SizedBox(height: 16),
                          
                          _buildTextField(
                            controller: _phoneController, 
                            label: 'Nomor HP', 
                            icon: Icons.phone_android_outlined,
                            onSurface: onSurface,
                            validator: (v) => v!.length < 10 ? 'Nomor HP tidak valid' : null,
                          ),
                          const SizedBox(height: 16),
                          
                          _buildTextField(
                            controller: _passwordController, 
                            label: 'Password', 
                            icon: Icons.lock_outline, 
                            onSurface: onSurface,
                            isPassword: true,
                            obscureText: _obscurePassword,
                            toggleIcon: () => setState(() => _obscurePassword = !_obscurePassword),
                            validator: (v) => v!.length < 6 ? 'Minimal 6 karakter' : null,
                          ),
                          const SizedBox(height: 16),

                          _buildTextField(
                            controller: _confirmPasswordController, 
                            label: 'Konfirmasi Password', 
                            icon: Icons.lock_reset, 
                            onSurface: onSurface,
                            isPassword: true,
                            obscureText: _obscureConfirm,
                            toggleIcon: () => setState(() => _obscureConfirm = !_obscureConfirm),
                            validator: (v) => v != _passwordController.text ? 'Password tidak sama' : null,
                          ),
                          
                          const SizedBox(height: 30),

                          SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleRegister,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: goldColor,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: _isLoading 
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                                : const Text('DAFTAR SEKARANG', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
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
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? toggleIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword ? obscureText : false,
      validator: validator,
      style: TextStyle(color: onSurface),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: onSurface.withOpacity(0.4), fontSize: 14),
        prefixIcon: Icon(icon, color: goldColor, size: 22),
        suffixIcon: isPassword ? IconButton(
          icon: Icon(obscureText ? Icons.visibility_off : Icons.visibility, color: onSurface.withOpacity(0.4), size: 20),
          onPressed: toggleIcon,
        ) : null,
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: onSurface.withOpacity(0.1))),
        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: goldColor)),
      ),
    );
  }
}
