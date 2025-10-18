import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/api_client.dart';
import '../models/booking.dart';
import '../utils/status_utils.dart';

class MyBookingsScreen extends StatefulWidget {
  final ApiClient api;
  final bool isLoggedIn; // true only for USER role
  final String? email;
  final String? name;
  final String? phone;

  const MyBookingsScreen({
    super.key,
    required this.api,
    required this.isLoggedIn,
    required this.email,
    required this.name,
    required this.phone,
  });

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  late Future<List<Booking>> _future;
  final df = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    _future = _loadBookings();
  }

  Future<List<Booking>> _loadBookings() async {
    final res = await widget.api.dio.get('/api/users/me/bookings');
    final data = res.data as Map<String, dynamic>;
    final list = (data['bookings'] as List).map((e) => Booking.fromMyBookingJson(e)).toList();
    return list;
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _loadBookings();
    });
  }

  Future<void> _cancel(int eventId) async {
    try {
      await widget.api.dio.post('/api/events/$eventId/cancel');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Booking cancelled')));
      _refresh();
    } on DioException catch (e) {
      final msg = e.response?.data?['message']?.toString() ?? e.message ?? 'Cancel failed';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Cancel failed: $e'), backgroundColor: Colors.red));
    }
  }

  Future<File> _generatePdf(Booking b) async {
    final pdf = pw.Document();
    final bookedAtStr = b.bookedAt != null ? DateFormat('dd MMM yyyy, HH:mm').format(b.bookedAt!) : 'N/A';
    final dateStr = b.eventDate != null ? df.format(b.eventDate!) : 'N/A';

    pdf.addPage(pw.Page(build: (ctx) {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('EventEase Booking', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 12),
          pw.Text('Booking ID: ${b.bookingCode}'),
          pw.Text('Booked At: $bookedAtStr'),
          pw.SizedBox(height: 16),
          pw.Text('User Details', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.Divider(),
          pw.Text('Name: ${widget.name ?? 'N/A'}'),
          pw.Text('Email: ${widget.email ?? 'N/A'}'),
          pw.Text('Phone: ${widget.phone ?? 'N/A'}'),
          pw.SizedBox(height: 16),
          pw.Text('Event Details', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.Divider(),
          pw.Text('Title: ${b.eventTitle}'),
          pw.Text('Description: ${b.eventDescription}'),
          pw.Text('Category: ${b.eventCategory}'),
          pw.Text('Date: $dateStr'),
          pw.Text('Time: ${b.eventTime ?? 'N/A'}'),
          pw.Text('Location: ${b.eventLocation}'),
        ],
      );
    }));

    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/EventEase');
    if (!await folder.exists()) await folder.create(recursive: true);
    final file = File('${folder.path}/booking_${b.bookingCode}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Bookings')),
        body: const Center(child: Text('Please login as User to view your bookings.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Booking>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(child: Text('Failed to load bookings: ${snap.error}'));
            }
            final items = snap.data ?? [];
            if (items.isEmpty) return const Center(child: Text('No bookings yet.'));

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final b = items[i];
                final status = getStatus(b.eventDate);
                Color chipColor;
                switch (status) {
                  case EventStatus.upcoming: chipColor = Colors.green; break;
                  case EventStatus.ongoing: chipColor = Colors.orange; break;
                  case EventStatus.completed: chipColor = Colors.grey; break;
                }

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(
                        children: [
                          Expanded(child: Text(b.eventTitle, style: const TextStyle(fontWeight: FontWeight.bold))),
                          Chip(label: Text(statusLabel(status)), backgroundColor: chipColor.withOpacity(0.15), labelStyle: TextStyle(color: chipColor)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(b.eventDescription, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),
                      Row(children: [
                        const Icon(Icons.calendar_today, size: 16),
                        const SizedBox(width: 6),
                        Text(b.eventDate != null ? df.format(b.eventDate!) : 'N/A'),
                        const SizedBox(width: 16),
                        const Icon(Icons.place, size: 16),
                        const SizedBox(width: 6),
                        Text(b.eventLocation),
                      ]),
                      const SizedBox(height: 6),
                      Text('Booking ID: ${b.bookingCode}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              try {
                                final file = await _generatePdf(b);
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved: ${file.path}')));
                                try { await OpenFilex.open(file.path); } catch (_) {}
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF failed: $e'), backgroundColor: Colors.red));
                              }
                            },
                            icon: const Icon(Icons.picture_as_pdf),
                            label: const Text('Save PDF'),
                          ),
                          const Spacer(),
                          if (status == EventStatus.upcoming)
                            TextButton.icon(
                              onPressed: () => _cancel(b.eventId),
                              icon: const Icon(Icons.cancel, color: Colors.red),
                              label: const Text('Cancel', style: TextStyle(color: Colors.red)),
                            )
                          else
                            const Text('Cancel unavailable', style: TextStyle(color: Colors.black45)),
                        ],
                      ),
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
