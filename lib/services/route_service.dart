/// Major cities and towns of Sindh, Pakistan served by this demo.
///
/// The catalogue lives in one place so the search form, the city picker and
/// the seat screen all share the same source of truth. The picker sorts the
/// names for display.
const sindhCities = <String>[
  'Badin',
  'Dadu',
  'FET',
  'Ghotki',
  'Hyderabad',
  'Jacobabad',
  'Jamshoro',
  'Karachi',
  'Kashmore',
  'Kotri',
  'Larkana',
  'Matiari',
  'Mithi',
  'Mirpurkhas',
  'Nooriabad',
  'Phatak',
  'Qambar',
  'Sanghar',
  'Shaheed Benazirabad',
  'Shikarpur',
  'Sukkur',
  'Tando Allahyar',
  'Tando Muhammad Khan',
  'Thatta',
  'Umerkot',
];

const defaultDepartureHours = [6, 10, 14, 18, 22];

/// 1 = Monday … 7 = Sunday.
const everyday = {1, 2, 3, 4, 5, 6, 7};

/// The three demo routes with no service right now. Service resumes on the
/// first day of the next month at 06:00. Change these pairs to demo any
/// other temporarily unavailable route.
const _suspendedPairs = {
  'karachi|thatta',
  'hyderabad|mirpurkhas',
  'sukkur|ghotki',
};

/// A scheduled bus service between two cities.
class BusRoute {
  const BusRoute({
    required this.from,
    required this.to,
    this.days = everyday,
    this.hours = defaultDepartureHours,
    this.suspended = false,
  });

  final String from;
  final String to;
  final Set<int> days;
  final List<int> hours;

  /// True when buses are temporarily withheld on this route.
  final bool suspended;
}

/// Every city pair is bookable in both directions, except the three demo
/// routes in [_suspendedPairs].
final List<BusRoute> busRoutes = [
  for (final from in sindhCities)
    for (final to in sindhCities)
      if (from != to)
        BusRoute(from: from, to: to, suspended: _isSuspended(from, to)),
];

/// Every location that can be used as a boarding point or destination.
final Set<String> supportedLocations = {...sindhCities};

String _normalize(String value) =>
    value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

bool _isSuspended(String from, String to) {
  final a = _normalize(from);
  final b = _normalize(to);
  return _suspendedPairs.contains('$a|$b') || _suspendedPairs.contains('$b|$a');
}

/// When the temporarily suspended demo routes start running again.
///
/// Fixed for the lifetime of the app process so the date the user sees does
/// not move while they browse. It rolls forward to the next month on the
/// next launch, keeping the demo realistic.
final DateTime serviceResumeAt = () {
  final now = DateTime.now();
  return DateTime(now.year, now.month + 1, 1, 6);
}();

DateTime nextResumeTime(DateTime now) => serviceResumeAt;

BusRoute? findRoute(String from, String to) {
  final a = _normalize(from);
  final b = _normalize(to);
  for (final route in busRoutes) {
    if (_normalize(route.from) == a && _normalize(route.to) == b) {
      return route;
    }
  }
  return null;
}

bool isSupportedRoute(String from, String to) => findRoute(from, to) != null;

bool hasServiceNow(String from, String to, {DateTime? now}) {
  final route = findRoute(from, to);
  if (route == null) return false;
  if (!route.suspended) return true;
  final current = now ?? DateTime.now();
  return !nextResumeTime(current).isAfter(current);
}

/// Destinations with a scheduled service from [city], for suggestions.
List<String> destinationsFrom(String city) {
  final a = _normalize(city);
  return busRoutes
      .where(
        (route) =>
            _normalize(route.from) == a && hasServiceNow(route.from, route.to),
      )
      .map((route) => route.to)
      .toList()
    ..sort();
}

class NextService {
  const NextService({required this.date, required this.time});

  final DateTime date;
  final DateTime time;
}

/// First departure on or after [fromDate] that has not already left.
/// For a suspended route this is the date service resumes.
NextService? nextServiceFor(
  String from,
  String to, {
  DateTime? fromDate,
  DateTime? now,
}) {
  final route = findRoute(from, to);
  if (route == null) return null;

  final current = now ?? DateTime.now();
  if (route.suspended) {
    final resume = nextResumeTime(current);
    final resumeDay = DateTime(resume.year, resume.month, resume.day);
    final pickedDay = fromDate == null
        ? null
        : DateTime(fromDate.year, fromDate.month, fromDate.day);
    if (resume.isAfter(current) &&
        (pickedDay == null || !pickedDay.isAfter(resumeDay))) {
      return NextService(date: resumeDay, time: resume);
    }
  }

  final start = fromDate ?? current;
  final base = DateTime(start.year, start.month, start.day);

  for (var offset = 0; offset <= 60; offset++) {
    final day = DateTime(base.year, base.month, base.day + offset);
    if (!route.days.contains(day.weekday)) continue;
    for (final hour in route.hours) {
      final departure = DateTime(day.year, day.month, day.day, hour);
      if (departure.isAfter(current)) {
        return NextService(date: day, time: departure);
      }
    }
  }
  return null;
}

String formatServiceDate(DateTime date) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
}

/// Returns a translated-placeholder message when the route cannot be booked.
String? routeValidationError(String from, String to) {
  final a = _normalize(from);
  final b = _normalize(to);
  if (a.isEmpty || b.isEmpty) {
    return 'Please select your boarding point and destination.';
  }
  if (a == b) {
    return 'Boarding and destination cannot be the same.';
  }
  if (!isSupportedRoute(a, b)) {
    return 'No service available from {from} to {to}. Choose another route.';
  }
  return null;
}
