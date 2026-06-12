import 'package:flutter/material.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class BookingSuccessScreen extends StatelessWidget {
  final Map<String, dynamic> bookingData;

  const BookingSuccessScreen({super.key, required this.bookingData});

  Future<void> _cancelBooking(BuildContext context) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan Booking?'),
        content: const Text('Apakah Anda yakin ingin membatalkan pesanan ini secara permanen?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('TIDAK')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('YA, BATALKAN', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final response = await http.delete(
          Uri.parse('https://barbergoid.vercel.app/api/bookings/${bookingData['id']}'),
        );
        if (response.statusCode == 200) {
          if (context.mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Booking Berhasil Dibatalkan')),
            );
          }
        }
      } catch (e) {
        debugPrint('Error membatalkan: $e');
      }
    }
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null) return "Rp 0";
    final formatter = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(amount is String ? int.tryParse(amount) ?? 0 : amount);
  }

  @override
  Widget build(BuildContext context) {
    final goldColor = const Color(0xFFD4AF37);
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final String displayCode = bookingData['booking_id'] ?? 'BGO-${bookingData['id']}';

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF121212) : const Color(0xFFFDFBF7),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          child: Column(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.green, size: 80),
              const SizedBox(height: 16),
              const Text('PESANAN DITERIMA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              const SizedBox(height: 8),
              Text(
                'Simpan tiket ini untuk bukti saat datang',
                textAlign: TextAlign.center,
                style: TextStyle(color: onSurface.withOpacity(0.5), fontSize: 13),
              ),
              const SizedBox(height: 30),
              
              // Tiket Konfirmasi
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 5))],
                ),
                child: Column(
                  children: [
                    // Bagian Atas: QR Code
                    Container(
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        color: goldColor.withOpacity(0.05),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: Column(
                        children: [
                          BarcodeWidget(
                            barcode: Barcode.qrCode(), 
                            data: displayCode,
                            width: 140,
                            height: 140,
                            color: onSurface,
                          ),
                          const SizedBox(height: 15),
                          Text(
                            displayCode,
                            style: const TextStyle(letterSpacing: 1, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                    
                    // Divider "Tiket"
                    Row(
                      children: [
                        SizedBox(height: 20, width: 10, child: DecoratedBox(decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, borderRadius: const BorderRadius.horizontal(right: Radius.circular(10))))),
                        Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: LayoutBuilder(builder: (context, constraints) {
                          return Flex(
                            direction: Axis.horizontal,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            mainAxisSize: MainAxisSize.max,
                            children: List.generate((constraints.constrainWidth() / 10).floor(), (index) => SizedBox(width: 5, height: 1, child: DecoratedBox(decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3))))),
                          );
                        }))),
                        SizedBox(height: 20, width: 10, child: DecoratedBox(decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, borderRadius: const BorderRadius.horizontal(left: Radius.circular(10))))),
                      ],
                    ),

                    // Bagian Bawah: Info Detail
                    Padding(
                      padding: const EdgeInsets.fromLTRB(25, 10, 25, 25),
                      child: Column(
                        children: [
                          _buildInfoRow('Layanan', bookingData['service_name'] ?? '-'),
                          _buildInfoRow('Barber', bookingData['barber_name'] ?? '-'),
                          _buildInfoRow('Tanggal', bookingData['booking_date'] ?? '-'),
                          _buildInfoRow('Waktu', bookingData['booking_time'] ?? '-'),
                          _buildInfoRow('Nomor Antrean', (bookingData['queue_number'] ?? '-').toString(), valueColor: goldColor, isBold: true),
                          const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(thickness: 0.5)),
                          _buildInfoRow('Total Bayar', _formatCurrency(bookingData['total_price']), valueColor: goldColor, isBold: true),
                          _buildInfoRow('Status Bayar', (bookingData['payment_status'] ?? 'Unpaid').toUpperCase(), valueColor: Colors.redAccent, fontSize: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
              
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: goldColor, 
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text('KEMBALI KE BERANDA', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => _cancelBooking(context),
                child: const Text('BATALKAN PESANAN', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor, bool isBold = false, double fontSize = 14}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(width: 20),
          Expanded(
            child: Text(
              value, 
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600, 
                fontSize: fontSize,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
