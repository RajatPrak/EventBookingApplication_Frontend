class Event {
  final int eventId;
  final String eventTitle;
  final String eventDescription;
  final String eventCategory;
  final DateTime? eventDate;
  final String? eventTime;
  final int totalSeats;
  final int bookedSeats;
  final String eventLocation;

  Event({
    required this.eventId,
    required this.eventTitle,
    required this.eventDescription,
    required this.eventCategory,
    required this.eventDate,
    required this.eventTime,
    required this.totalSeats,
    required this.bookedSeats,
    required this.eventLocation,
  });

  factory Event.fromJson(Map<String, dynamic> j) {
    dynamic id = j['eventId'] ?? j['event_id'];
    dynamic title = j['eventTitle'] ?? j['event_title'];
    dynamic desc = j['eventDescription'] ?? j['event_description'];
    dynamic cat = j['eventCategory'] ?? j['event_category'];
    dynamic date = j['eventDate'] ?? j['event_date'];
    dynamic time = j['eventTime'] ?? j['event_time'];
    dynamic total = j['totalSeats'] ?? j['total_seats'];
    dynamic booked = j['bookedSeats'] ?? j['booked_seats'];
    dynamic loc = j['eventLocation'] ?? j['event_location'];

    return Event(
      eventId: (id as num).toInt(),
      eventTitle: title ?? '',
      eventDescription: desc ?? '',
      eventCategory: cat ?? '',
      eventDate: date != null ? DateTime.parse(date) : null,
      eventTime: time,
      totalSeats: (total ?? 0 as num).toInt(),
      bookedSeats: (booked ?? 0 as num).toInt(),
      eventLocation: loc ?? '',
    );
  }
}
