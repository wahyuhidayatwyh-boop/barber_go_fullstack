import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  List<dynamic> _historyList = [];
  bool _isLoading = true;
  final Color goldColor = const Color(0xFFD4AF37);
  final String baseUrl = 'https://barbergoid.vercel.app';

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('userId');

    if (userId == null) {
      setState(() => _isLoading = false);
      return;
    }

    final String apiUrl = '$baseUrl/api/booking-history?user_id=$userId';
    try {
      final response = await http.get(
        Uri.parse(apiUrl),
        headers: {
          'Accept': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _historyList = data['data'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error riwayat: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF121212) : const Color(0xFFFDFBF7),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: onSurface, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Riwayat Pesanan', style: TextStyle(color: onSurface, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFD4AF37)))
          : _historyList.isEmpty
              ? _buildEmptyState(onSurface)
              : RefreshIndicator(
                  onRefresh: _fetchHistory,
                  color: goldColor,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    itemCount: _historyList.length,
                    itemBuilder: (context, index) {
                      final item = _historyList[index];
                      return _buildHistoryCard(item, onSurface);
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState(Color onSurface) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy_outlined, size: 70, color: goldColor.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('Belum ada pesanan', style: TextStyle(color: onSurface.withOpacity(0.5), fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(dynamic item, Color onSurface) {
    Color statusColor = Colors.orange;
    String rawStatus = (item['status'] ?? 'pending').toString().toLowerCase();
    String statusText;
    
    if (rawStatus == 'completed' || rawStatus == 'done' || rawStatus == 'selesai') {
      statusColor = Colors.green;
      statusText = 'Selesai';
    } else if (rawStatus == 'cancelled' || rawStatus == 'batal' || rawStatus == 'dibatalkan') {
      statusColor = Colors.redAccent;
      statusText = 'Dibatalkan';
    } else if (rawStatus == 'confirmed' || rawStatus == 'check-in' || rawStatus == 'checkin') {
      statusColor = const Color(0xFFD4AF37);
      statusText = 'Check-in';
    } else if (rawStatus == 'in_progress' || rawStatus == 'processing' || rawStatus == 'cukur') {
      statusColor = Colors.blue;
      statusText = 'Sedang Dicukur';
    } else {
      statusColor = Colors.orange;
      statusText = 'Menunggu';
    }

    final String bookingCode = item['booking_id'] ?? 'BGO-${item['id']}';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border.all(color: onSurface.withOpacity(0.05)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // Bagian Header Card (Kode & Status)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: goldColor.withOpacity(0.05),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      bookingCode,
                      style: TextStyle(color: goldColor, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                    child: Text(statusText, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            // Bagian Body Card
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    height: 50,
                    width: 50,
                    decoration: BoxDecoration(color: goldColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.content_cut, color: goldColor, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['service_name'] ?? 'Layanan',
                          style: TextStyle(color: onSurface, fontWeight: FontWeight.bold, fontSize: 15),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.person_outline, size: 14, color: onSurface.withOpacity(0.4)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                "Barber: ${item['barber_name'] ?? '-'}",
                                style: TextStyle(color: onSurface.withOpacity(0.5), fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.calendar_today_outlined, size: 14, color: onSurface.withOpacity(0.4)),
                            const SizedBox(width: 4),
                            Text(
                              "${item['booking_date']} | ${item['booking_time']}",
                              style: TextStyle(color: onSurface.withOpacity(0.5), fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
