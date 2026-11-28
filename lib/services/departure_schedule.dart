import 'route_service.dart';

const departureHours = defaultDepartureHours;

/// Departures for [day], filtered by the route's service days and hours.
/// When no route is supplied, the full daily timetable is returned.
List<DateTime> departuresFor(DateTime day, DateTime now, {BusRoute? route}) {
  if (route == null) {
    return [
      for (final hour in departureHours)
        DateTime(day.year, day.month, day.day, hour),
    ].where((departure) => departure.isAfter(now)).toList();
  }
  if (!route.days.contains(day.weekday)) return [];
  if (route.suspended) {
    final resume = nextResumeTime(now);
    final resumeDay = DateTime(resume.year, resume.month, resume.day);
    if (day.isBefore(resumeDay)) return [];
  }
  final hours = route.hours;
  return [
    for (final hour in hours) DateTime(day.year, day.month, day.day, hour),
  ].where((departure) => departure.isAfter(now)).toList();
}

String formatDepartureTime(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final period = time.hour < 12 ? 'AM' : 'PM';
  return '$hour:${time.minute.toString().padLeft(2, '0')} $period';
}
