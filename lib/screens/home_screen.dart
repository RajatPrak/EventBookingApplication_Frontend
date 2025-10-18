import 'package:dio/dio.dart';
import 'package:event_booking_koders/main.dart'; // for GLOBAl_TOKEN
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../models/event.dart';
import '../utils/status_utils.dart';

class HomeScreen extends StatefulWidget {
  final ApiClient api;
  final bool isLoggedIn;
  final String? role; // "USER" or "ADMIN"
  final VoidCallback onLogout;
  final VoidCallback goUserLogin;
  final VoidCallback goAdminLogin;
  final VoidCallback goRegister;
  final VoidCallback goBookings;

  const HomeScreen({
    super.key,
    required this.api,
    required this.isLoggedIn,
    required this.role,
    required this.onLogout,
    required this.goUserLogin,
    required this.goAdminLogin,
    required this.goRegister,
    required this.goBookings,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Event>> _future;
  final df = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    _future = _fetchEvents();
  }

  Future<List<Event>> _fetchEvents() async {
    final Response res = await widget.api.dio.get('/api/events');
    return (res.data as List).map((e) => Event.fromJson(e)).toList();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _fetchEvents();
    });
  }

  Future<void> _bookEvent(int eventId) async {
    try {
      await widget.api.dio.post(
        '/api/events/$eventId/book',
        options: Options(headers: {
          'Authorization': 'Bearer $GLOBAl_TOKEN',
        }),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booked successfully')),
      );
      await _refresh();
    } on DioException catch (e) {
      final resp = e.response?.data;
      final msg = resp is Map && resp['message'] != null
          ? resp['message'].toString()
          : e.message ?? 'Booking failed';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking failed: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> showEventDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();

    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final categoryController = TextEditingController();
    final locationController = TextEditingController();
    final seatsController = TextEditingController();

    DateTime? selectedDate;
    TimeOfDay? selectedTime;
    bool isLoading = false;
    String? error;

    Future<void> pickDate() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(2024),
        lastDate: DateTime(2100),
      );
      if (picked != null) selectedDate = picked;
    }

    Future<void> pickTime() async {
      final picked = await showTimePicker(
        context: context,
        initialTime: const TimeOfDay(hour: 19, minute: 0),
      );
      if (picked != null) selectedTime = picked;
    }

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text("Create Event"),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Event Title'),
                        validator: (v) => v == null || v.isEmpty ? 'Enter title' : null,
                      ),
                      TextFormField(
                        controller: descriptionController,
                        decoration: const InputDecoration(labelText: 'Event Description'),
                        validator: (v) => v == null || v.isEmpty ? 'Enter description' : null,
                      ),
                      TextFormField(
                        controller: categoryController,
                        decoration: const InputDecoration(labelText: 'Category'),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                await pickDate();
                                setState(() {});
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(labelText: 'Event Date'),
                                child: Text(
                                  selectedDate == null
                                      ? 'Select date'
                                      : DateFormat('yyyy-MM-dd').format(selectedDate!),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                await pickTime();
                                setState(() {});
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(labelText: 'Event Time'),
                                child: Text(
                                  selectedTime == null
                                      ? 'Select time'
                                      : selectedTime!.format(context),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      TextFormField(
                        controller: seatsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Total Seats'),
                        validator: (v) => v == null || v.isEmpty ? 'Enter seats' : null,
                      ),
                      TextFormField(
                        controller: locationController,
                        decoration: const InputDecoration(labelText: 'Event Location'),
                        validator: (v) => v == null || v.isEmpty ? 'Enter location' : null,
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          error!,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.pop(ctx),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                    if (!formKey.currentState!.validate()) return;
                    if (selectedDate == null || selectedTime == null) {
                      setState(() => error = 'Please select both date and time.');
                      return;
                    }

                    final totalSeats = int.tryParse(seatsController.text.trim());
                    if (totalSeats == null) {
                      setState(() => error = 'Total seats must be a number');
                      return;
                    }

                    setState(() {
                      isLoading = true;
                      error = null;
                    });

                    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate!);
                    final timeStr =
                        "${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}:00";

                    final body = {
                      "eventTitle": titleController.text.trim(),
                      "eventDescription": descriptionController.text.trim(),
                      "eventCategory": categoryController.text.trim(),
                      "eventDate": dateStr,
                      "eventTime": timeStr,
                      "totalSeats": totalSeats,
                      "eventLocation": locationController.text.trim(),
                    };

                    try {
                      await widget.api.dio.post(
                        "/api/events",
                        data: body,
                        options: Options(headers: {
                          'Authorization': 'Bearer $GLOBAl_TOKEN',
                          'Content-Type': 'application/json',
                        }),
                      );

                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Event created successfully")),
                        );
                        await _refresh();
                      }
                    } on DioException catch (e) {
                      final resp = e.response?.data;
                      setState(() {
                        error = resp is Map
                            ? (resp['message']?.toString() ?? 'Request failed')
                            : resp?.toString() ?? e.message ?? 'Request failed';
                      });
                    } catch (e) {
                      setState(() => error = 'Error: $e');
                    } finally {
                      if (ctx.mounted) {
                        setState(() => isLoading = false);
                      }
                    }
                  },
                  child: isLoading
                      ? const SizedBox(
                      width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text("Submit"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUser = widget.isLoggedIn && widget.role == 'USER';
    final isAdmin = widget.isLoggedIn && widget.role == 'ADMIN';

    return Scaffold(
      floatingActionButton: isAdmin
          ? FloatingActionButton(
        onPressed: () {
          showEventDialog(context);
        },
        child: const Icon(Icons.add),
      )
          : null,
      appBar: AppBar(
        title: const Text('EventEase'),
        actions: [
          if (!widget.isLoggedIn) ...[
            TextButton(onPressed: widget.goUserLogin, child: const Text('User Login')),
            TextButton(onPressed: widget.goAdminLogin, child: const Text('Admin Login')),
            TextButton(onPressed: widget.goRegister, child: const Text('Register')),
          ] else ...[
            if (isUser) TextButton(onPressed: widget.goBookings, child: const Text('My Bookings')),
            if (isAdmin)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0),
                child: Center(
                    child: Text('Admin', style: TextStyle(fontWeight: FontWeight.w600))),
              ),
            TextButton(onPressed: widget.onLogout, child: const Text('Logout')),
          ],
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.deepPurple.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Welcome to EventEase!\nBrowse and book events with ease.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<Event>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Text('Failed to load events: ${snap.error}');
                }
                final events = snap.data ?? [];
                if (events.isEmpty) return const Text('No events available.');

                return Column(
                  children: events
                      .map(
                        (e) => _EventCard(
                      id: e.eventId.toString(),
                      isUserAdmin: isAdmin,
                      event: e,
                      isUser: isUser,
                      onBook: () => _bookEvent(e.eventId),
                      df: df,
                      api: widget.api,
                      onRefresh: _refresh,
                    ),
                  )
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EventCard extends StatefulWidget {
  final String id;
  final Event event;
  final bool isUser;
  final VoidCallback onBook;
  final DateFormat df;
  final bool isUserAdmin;
  final ApiClient api;
  final Future<void> Function() onRefresh;

  const _EventCard({
    required this.id,
    required this.event,
    required this.isUser,
    required this.onBook,
    required this.df,
    required this.isUserAdmin,
    required this.api,
    required this.onRefresh,
  });

  @override
  State<_EventCard> createState() => _EventCardState();
}

class _EventCardState extends State<_EventCard> {
  Future<void> deleteEvent() async {
    try {
      final response = await widget.api.dio.delete(
        '/api/events/${widget.id}',
        options: Options(headers: {
          'Authorization': 'Bearer $GLOBAl_TOKEN',
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Deleted successfully")),
          );
        }
        await widget.onRefresh();
      }
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? (e.response?.data['message']?.toString() ?? 'Delete failed')
          : e.message ?? 'Delete failed';
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error while deleting: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> showUpdateDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();

    final titleController = TextEditingController(text: widget.event.eventTitle);
    final descriptionController =
    TextEditingController(text: widget.event.eventDescription);
    final categoryController = TextEditingController(text: widget.event.eventCategory);
    final locationController = TextEditingController(text: widget.event.eventLocation);
    final seatsController =
    TextEditingController(text: widget.event.totalSeats.toString());

    DateTime? selectedDate = widget.event.eventDate; // if your model is DateTime
    TimeOfDay? selectedTime; // fill if you store time separately
    bool isLoading = false;
    String? error;

    Future<void> pickDate() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: selectedDate ?? DateTime.now(),
        firstDate: DateTime(2024),
        lastDate: DateTime(2100),
      );
      if (picked != null) selectedDate = picked;
    }

    Future<void> pickTime() async {
      final picked = await showTimePicker(
        context: context,
        initialTime: const TimeOfDay(hour: 19, minute: 0),
      );
      if (picked != null) selectedTime = picked;
    }

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text("Update Event"),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Event Title'),
                        validator: (v) => v == null || v.isEmpty ? 'Enter title' : null,
                      ),
                      TextFormField(
                        controller: descriptionController,
                        decoration: const InputDecoration(labelText: 'Event Description'),
                        validator: (v) => v == null || v.isEmpty ? 'Enter description' : null,
                      ),
                      TextFormField(
                        controller: categoryController,
                        decoration: const InputDecoration(labelText: 'Category'),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                await pickDate();
                                setState(() {});
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(labelText: 'Event Date'),
                                child: Text(
                                  selectedDate == null
                                      ? 'Select date'
                                      : DateFormat('yyyy-MM-dd').format(selectedDate!),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                await pickTime();
                                setState(() {});
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(labelText: 'Event Time'),
                                child: Text(
                                  selectedTime == null
                                      ? 'Select time'
                                      : selectedTime!.format(context),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      TextFormField(
                        controller: seatsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Total Seats'),
                        validator: (v) => v == null || v.isEmpty ? 'Enter seats' : null,
                      ),
                      TextFormField(
                        controller: locationController,
                        decoration: const InputDecoration(labelText: 'Event Location'),
                        validator: (v) => v == null || v.isEmpty ? 'Enter location' : null,
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          error!,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.pop(ctx),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                    if (!formKey.currentState!.validate()) return;
                    if (selectedDate == null || selectedTime == null) {
                      setState(() => error = 'Please select both date and time.');
                      return;
                    }

                    final totalSeats = int.tryParse(seatsController.text.trim());
                    if (totalSeats == null) {
                      setState(() => error = 'Total seats must be a number');
                      return;
                    }

                    setState(() {
                      isLoading = true;
                      error = null;
                    });

                    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate!);
                    final timeStr =
                        "${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}:00";

                    final body = {
                      "eventTitle": titleController.text.trim(),
                      "eventDescription": descriptionController.text.trim(),
                      "eventCategory": categoryController.text.trim(),
                      "eventDate": dateStr,
                      "eventTime": timeStr,
                      "totalSeats": totalSeats,
                      "eventLocation": locationController.text.trim(),
                    };

                    try {
                      await widget.api.dio.put(
                        '/api/events/${widget.id}',
                        data: body,
                        options: Options(headers: {
                          'Authorization': 'Bearer $GLOBAl_TOKEN',
                          'Content-Type': 'application/json',
                        }),
                      );

                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Event updated successfully")),
                        );
                        await widget.onRefresh();
                      }
                    } on DioException catch (e) {
                      final resp = e.response?.data;
                      setState(() {
                        error = resp is Map
                            ? (resp['message']?.toString() ?? 'Request failed')
                            : resp?.toString() ?? e.message ?? 'Request failed';
                      });
                    } catch (e) {
                      setState(() => error = 'Error: $e');
                    } finally {
                      if (ctx.mounted) {
                        setState(() => isLoading = false);
                      }
                    }
                  },
                  child: isLoading
                      ? const SizedBox(
                      width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text("Submit"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = getStatus(widget.event.eventDate);
    Color chipColor;
    switch (status) {
      case EventStatus.upcoming:
        chipColor = Colors.green;
        break;
      case EventStatus.ongoing:
        chipColor = Colors.orange;
        break;
      case EventStatus.completed:
        chipColor = Colors.grey;
        break;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.event.eventTitle,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              if (widget.isUserAdmin)
                IconButton(
                  onPressed: deleteEvent,
                  icon: const Icon(Icons.delete, color: Colors.red),
                ),
              if (widget.isUserAdmin)
                IconButton(
                  onPressed: () {
                    showUpdateDialog(context);
                  },
                  icon: const Icon(Icons.edit, color: Colors.deepPurple),
                ),
              Chip(
                label: Text(statusLabel(status)),
                backgroundColor: chipColor.withOpacity(0.15),
                labelStyle: TextStyle(color: chipColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(widget.event.eventDescription, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 16),
              const SizedBox(width: 6),
              Text(widget.event.eventDate != null ? widget.df.format(widget.event.eventDate!) : 'N/A'),
              const SizedBox(width: 16),
              const Icon(Icons.place, size: 16),
              const SizedBox(width: 6),
              Text(widget.event.eventLocation),
            ],
          ),
          const SizedBox(height: 8),
          Text('Seats: ${widget.event.bookedSeats}/${widget.event.totalSeats}'),
          const SizedBox(height: 8),
          if (widget.isUser && status == EventStatus.upcoming)
            FilledButton(onPressed: widget.onBook, child: const Text('Book')),
          if (!widget.isUser) const SizedBox.shrink(),
        ]),
      ),
    );
  }
}