enum EventStatus { upcoming, ongoing, completed }

EventStatus getStatus(DateTime? eventDate) {
  if (eventDate == null) return EventStatus.upcoming;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final d = DateTime(eventDate.year, eventDate.month, eventDate.day);
  if (d.isAfter(today)) return EventStatus.upcoming;
  if (d.isAtSameMomentAs(today)) return EventStatus.ongoing;
  return EventStatus.completed;
}

String statusLabel(EventStatus s) {
  switch (s) {
    case EventStatus.upcoming: return 'Upcoming';
    case EventStatus.ongoing: return 'Ongoing';
    case EventStatus.completed: return 'Completed';
  }
}
