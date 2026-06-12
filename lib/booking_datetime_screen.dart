import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart'; 
import 'booking_success_screen.dart';
import 'notification_service.dart';

class BookingDatetimeScreen extends StatefulWidget {
  final String selectedService;
  final String selectedBarber;
  final String price;

  const BookingDatetimeScreen({
    super.key,
    required this.selectedService,
    required this.selectedBarber,
    required this.price,
  });

  @override
  State<BookingDatetimeScreen> createState() => _BookingDatetimeScreenState();
}

class _BookingDatetimeScreenState extends State<BookingDatetimeScreen> {
  DateTime _selectedDate = DateTime.now();
  String? _selectedTime;
  List<String> _occupiedSlots = [];
  bool _isLoadingSlots = false;
  bool _isSubmitting = false;

  final List<String> _timeSlots = [
    "09:00", "10:00", "11:00", "12:00", 
    "13:00", "14:00", "15:00", "16:00", 
    "17:00", "18:00", "19:00", "20:00"
  ];

  @override
  void initState() {
    super.initState();
    _fetchOccupiedSlots();
  }

  Future<void> _fetchOccupiedSlots() async {
    setState(() => _isLoadingSlots = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final url = 'https://barbergoid.vercel.app/api/occupied-slots?date=$dateStr&barber=${widget.selectedBarber}';

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Accept': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.headers['content-type']?.contains('application/json') ?? false) {
        if (response.statusCode == 200) {
          setState(() {
            _occupiedSlots = List<String>.from(jsonDecode(response.body));
            _selectedTime = null;
            _isLoadingSlots = false;
          });
        }
      }
    } catch (e) {
      debugPrint("Error Fetch Slots: $e");
      setState(() => _isLoadingSlots = false);
    }
  }

  Future<void> _submitBooking() async {
    setState(() => _isSubmitting = true);
    
    // AMBIL ID USER DARI SHAREDPREFERENCES
    final prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt('userId');

    if (userId == null) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Sesi login berakhir, silakan login ulang")),
        );
      }
      return;
    }

    // --- BAGIAN PERBAIKAN HARGA ---
    final String cleanPriceStr = widget.price.replaceAll('Rp ', '').replaceAll('.', '').trim();
    final int cleanPrice = int.tryParse(cleanPriceStr) ?? 0;

    // Syarat 1 & 2: URL Persis /api/bookings tanpa slash di akhir
    const url = 'https://barbergoid.vercel.app/api/bookings';
    
    final Map<String, dynamic> bookingPayload = {
      "service_name": widget.selectedService,
      "barber_name": widget.selectedBarber,
      "booking_date": DateFormat('yyyy-MM-dd').format(_selectedDate),
      "booking_time": _selectedTime,
      "user_id": userId,
      "total_price": cleanPrice,
    };

    try {
      final response = await http.post(
        Uri.parse(url),
        // Syarat 3: Header lengkap untuk API Laravel
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
        // Syarat 4: jsonEncode data booking
        body: jsonEncode(bookingPayload),
      ).timeout(const Duration(seconds: 15));

      setState(() => _isSubmitting = false);

      if (response.headers['content-type']?.contains('application/json') ?? false) {
        final responseData = jsonDecode(response.body);
        
        if (response.statusCode == 200 || response.statusCode == 201) {
          if (!mounted) return;

          // NOTIFIKASI LANGSUNG SETELAH BERHASIL BOOKING
          NotificationService.showNotification(
            id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            title: 'Booking Berhasil!',
            body: 'Yeay! Booking ${widget.selectedService} dengan ${widget.selectedBarber} berhasil dikonfirmasi.',
          );

          // JADWALKAN NOTIFIKASI 1 JAM, 30 MENIT, DAN 15 MENIT SEBELUM CUKUR
          try {
            if (_selectedTime != null) {
              final timeParts = _selectedTime!.split(':');
              final bookingDateTime = DateTime(
                _selectedDate.year,
                _selectedDate.month,
                _selectedDate.day,
                int.parse(timeParts[0]),
                int.parse(timeParts[1]),
              );
              
              final int baseId = bookingDateTime.millisecondsSinceEpoch ~/ 1000;

              // 1 Jam Sebelum
              final notifyTime1Hour = bookingDateTime.subtract(const Duration(hours: 1));
              if (notifyTime1Hour.isAfter(DateTime.now())) {
                NotificationService.scheduleNotification(
                  id: baseId + 1,
                  title: 'Pengingat Cukur (1 Jam Lagi)',
                  body: 'Siap-siap! Jadwal cukur kamu dengan ${widget.selectedBarber} akan dimulai dalam 1 jam.',
                  scheduledDate: notifyTime1Hour,
                );
              }

              // 30 Menit Sebelum
              final notifyTime30Min = bookingDateTime.subtract(const Duration(minutes: 30));
              if (notifyTime30Min.isAfter(DateTime.now())) {
                NotificationService.scheduleNotification(
                  id: baseId + 2,
                  title: 'Pengingat Cukur (30 Menit Lagi)',
                  body: 'Segera meluncur! Jadwal cukur kamu tinggal 30 menit lagi.',
                  scheduledDate: notifyTime30Min,
                );
              }

              // 15 Menit Sebelum
              final notifyTime15Min = bookingDateTime.subtract(const Duration(minutes: 15));
              if (notifyTime15Min.isAfter(DateTime.now())) {
                NotificationService.scheduleNotification(
                  id: baseId + 3,
                  title: 'Pengingat Cukur (15 Menit Lagi)',
                  body: 'Halo! Jadwal cukur kamu untuk ${widget.selectedService} akan dimulai dalam 15 menit. Jangan telat ya!',
                  scheduledDate: notifyTime15Min,
                );
              }
            }
          } catch (e) {
            debugPrint('Gagal menjadwalkan notifikasi: $e');
          }

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => BookingSuccessScreen(
                bookingData: responseData['data'] ?? bookingPayload,
              ),
            ),
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error: ${responseData['message'] ?? response.statusCode}")),
          );
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Server mengirim respon tidak valid (Bukan JSON).")),
        );
        debugPrint("Error Response: ${response.body}");
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Koneksi Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final goldColor = const Color(0xFFD4AF37);
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      appBar: AppBar(title: const Text("Pilih Jadwal")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Pilih Tanggal", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            CalendarDatePicker(
              initialDate: _selectedDate,
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 14)),
              onDateChanged: (date) {
                setState(() => _selectedDate = date);
                _fetchOccupiedSlots();
              },
            ),
            const SizedBox(height: 30),
            const Text("Pilih Jam", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            _isLoadingSlots 
              ? const Center(child: CircularProgressIndicator())
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4, childAspectRatio: 2.2, mainAxisSpacing: 10, crossAxisSpacing: 10
                  ),
                  itemCount: _timeSlots.length,
                  itemBuilder: (context, index) {
                    final time = _timeSlots[index];
                    final isOccupied = _occupiedSlots.contains(time);
                    final isSelected = _selectedTime == time;

                    return GestureDetector(
                      onTap: isOccupied ? null : () => setState(() => _selectedTime = time),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected ? goldColor : (isOccupied ? Colors.grey[800] : Colors.transparent),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isOccupied ? Colors.transparent : goldColor),
                        ),
                        child: Text(
                          time,
                          style: TextStyle(
                            color: isSelected ? Colors.black : (isOccupied ? Colors.grey : onSurface),
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            decoration: isOccupied ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                    );
                  },
                ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: (_selectedTime == null || _isSubmitting) ? null : _submitBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: goldColor,
                  foregroundColor: Colors.black,
                  disabledBackgroundColor: Colors.grey[800],
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSubmitting 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                  : const Text("KONFIRMASI SEKARANG", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
