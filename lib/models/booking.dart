class Booking {
  final String bookingCode;
  final int eventId;
  final String eventTitle;
  final String eventDescription;
  final String eventCategory;
  final DateTime? eventDate;
  final String? eventTime;
  final String eventLocation;
  final DateTime? bookedAt;

  Booking({
    required this.bookingCode,
    required this.eventId,
    required this.eventTitle,
    required this.eventDescription,
    required this.eventCategory,
    required this.eventDate,
    required this.eventTime,
    required this.eventLocation,
    this.bookedAt,
  });

  // From POST /api/events/{id}/book
  factory Booking.fromBookingResponse(Map<String, dynamic> j) => Booking(
    bookingCode: j['bookingCode'],
    eventId: (j['eventId'] as num).toInt(),
    eventTitle: j['eventTitle'],
    eventDescription: j['eventDescription'] ?? '',
    eventCategory: j['eventCategory'] ?? '',
    eventDate: j['eventDate'] != null ? DateTime.parse(j['eventDate']) : null,
    eventTime: j['eventTime'],
    eventLocation: j['eventLocation'] ?? '',
    bookedAt: DateTime.now(),
  );

  // From GET /api/users/me/bookings (list item)
  factory Booking.fromMyBookingJson(Map<String, dynamic> j) => Booking(
    bookingCode: j['bookingCode'],
    eventId: (j['eventId'] as num).toInt(),
    eventTitle: j['eventTitle'],
    eventDescription: j['eventDescription'] ?? '',
    eventCategory: j['eventCategory'] ?? '',
    eventDate: j['eventDate'] != null ? DateTime.parse(j['eventDate']) : null,
    eventTime: j['eventTime'],
    eventLocation: j['eventLocation'] ?? '',
    bookedAt: j['bookedAt'] != null ? DateTime.parse(j['bookedAt']) : null,
  );
}
