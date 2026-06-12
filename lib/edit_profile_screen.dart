import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class EditProfileScreen extends StatefulWidget {
  final String currentName;
  final String currentEmail;
  final String currentPhone;

  const EditProfileScreen({
    super.key,
    required this.currentName,
    required this.currentEmail,
    required this.currentPhone,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  
  File? _imageFile;
  String? _currentImageUrl;
  bool _isUpdating = false;
  int _imageVersion = 0;
  final goldColor = const Color(0xFFD4AF37);

  // KONSTANTA BACKEND
  static const String serverHost = 'barbergoid.vercel.app';
  static const String baseUrl = 'https://barbergoid.vercel.app';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
    _emailController = TextEditingController(text: widget.currentEmail);
    _phoneController = TextEditingController(text: widget.currentPhone);
    _loadCurrentImage();
  }

  Future<void> _loadCurrentImage() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentImageUrl = prefs.getString('userImage');
      _imageVersion = prefs.getInt('userImageVersion') ?? 0;
    });
  }

  String _fixImageUrl(String url) {
    String fixedUrl = url
        .replaceAll('localhost', serverHost)
        .replaceAll('127.0.0.1', serverHost)
        .replaceAll('10.190.1.123', serverHost)
        .replaceAll('192.168.1.16', serverHost);

    if (_imageVersion > 0) {
      if (fixedUrl.contains('?')) {
        fixedUrl = '$fixedUrl&lv=$_imageVersion';
      } else {
        fixedUrl = '$fixedUrl?lv=$_imageVersion';
      }
    }
    return fixedUrl;
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() {
        _imageFile = File(image.path);
      });
    }
  }

  Future<void> _handleUpdate() async {
    if (_nameController.text.isEmpty) {
      _showSnackBar("Nama wajib diisi", Colors.orange);
      return;
    }

    setState(() => _isUpdating = true);
    final prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt('userId');

    if (userId == null) {
      setState(() => _isUpdating = false);
      _showSnackBar("Sesi berakhir, silakan login ulang", Colors.red);
      return;
    }

    try {
      final String apiUrl = '$baseUrl/api/update-profile';
      var request = http.MultipartRequest('POST', Uri.parse(apiUrl));

      // Header WAJIB agar Laravel mengenali ini sebagai API
      request.headers.addAll({
        'Accept': 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
      });

      request.fields['user_id'] = userId.toString();
      request.fields['name'] = _nameController.text.trim();
      request.fields['email'] = _emailController.text.trim();
      request.fields['phone'] = _phoneController.text.trim();

      if (_imageFile != null) {
        // Cek ukuran file (Vercel limit 4.5MB)
        int fileSize = await _imageFile!.length();
        if (fileSize > 4 * 1024 * 1024) { 
           _showSnackBar("Ukuran foto terlalu besar (Max 4MB)", Colors.orange);
           setState(() => _isUpdating = false);
           return;
        }

        request.files.add(await http.MultipartFile.fromPath(
          'image', 
          _imageFile!.path,
        ));
      }

      // Kirim Request dengan Timeout 60 detik
      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint("Update Profile Status: ${response.statusCode}");

      if (response.headers['content-type']?.contains('application/json') ?? false) {
        final data = jsonDecode(response.body);

        if (response.statusCode == 200 && data['status'] == 'success') {
          final userData = data['user'];
          
          await prefs.setString('userName', userData['name'] ?? '');
          await prefs.setString('userEmail', userData['email'] ?? '');
          await prefs.setString('userPhone', userData['phone'] ?? '');

          if (userData['image_url'] != null) {
            int currentVersion = prefs.getInt('userImageVersion') ?? 0;
            int newVersion = currentVersion + 1;
            await prefs.setInt('userImageVersion', newVersion);
            _imageVersion = newVersion;
            
            String fixedUrl = _fixImageUrl(userData['image_url']);
            await prefs.setString('userImage', fixedUrl);
          }

          if (mounted) {
            setState(() => _isUpdating = false);
            _showSnackBar("Profil Berhasil Diupdate!", Colors.green);
            Navigator.pop(context, true); 
          }
        } else {
          setState(() => _isUpdating = false);
          _showSnackBar(data['message'] ?? "Gagal menyimpan perubahan", Colors.red);
        }
      } else {
        setState(() => _isUpdating = false);
        if (response.statusCode == 413) {
          _showSnackBar("Gagal: Ukuran foto terlalu besar untuk server.", Colors.red);
        } else {
          _showSnackBar("Server Error (${response.statusCode}). Coba lagi nanti.", Colors.red);
        }
        debugPrint("HTML Error: ${response.body}");
      }
    } catch (e) {
      setState(() => _isUpdating = false);
      _showSnackBar("Gagal terhubung ke server. Periksa internet.", Colors.red);
      debugPrint("Update Error: $e");
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Edit Profil', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_isUpdating)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFD4AF37)))),
            )
          else
            TextButton(
              onPressed: _handleUpdate,
              child: Text('SIMPAN', style: TextStyle(color: goldColor, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.grey[800],
                    child: ClipOval(
                      child: _imageFile != null
                          ? Image.file(_imageFile!, width: 120, height: 120, fit: BoxFit.cover)
                          : Image.network(
                              _currentImageUrl != null && _currentImageUrl!.isNotEmpty
                                  ? _fixImageUrl(_currentImageUrl!)
                                  : 'https://i.pravatar.cc/150?u=user',
                              width: 120, height: 120, fit: BoxFit.cover,
                              errorBuilder: (context, error, _) =>
                                  Icon(Icons.person, size: 60, color: Colors.grey[400]),
                            ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: goldColor, shape: BoxShape.circle),
                        child: const Icon(Icons.camera_alt, color: Colors.black, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            _buildTextField('Nama Lengkap', _nameController, Icons.person_outline),
            const SizedBox(height: 20),
            _buildTextField('Email', _emailController, Icons.email_outlined),
            const SizedBox(height: 20),
            _buildTextField('Nomor HP', _phoneController, Icons.phone_android_outlined),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: goldColor, size: 20),
            filled: true,
            fillColor: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }
}
