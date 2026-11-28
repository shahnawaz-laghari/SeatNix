import 'package:flutter_test/flutter_test.dart';

import 'package:seatnix/services/departure_schedule.dart';
import 'package:seatnix/services/route_service.dart';

void main() {
  group('departuresFor', () {
    test('returns only future departures from the default timetable', () {
      final day = DateTime(2026, 11, 28);
      final departures = departuresFor(day, DateTime(2026, 11, 28, 10, 30));

      expect(departures.map((d) => d.hour), [14, 18, 22]);
    });

    test('returns every hour when nothing has departed yet', () {
      expect(
        departuresFor(DateTime(2026, 11, 28), DateTime(2026, 11, 28, 1)),
        hasLength(departureHours.length),
      );
    });

    test('respects a route service day and hours', () {
      final route = BusRoute(from: 'A', to: 'B', days: {1, 3}, hours: [8, 16]);

      expect(
        departuresFor(
          DateTime(2026, 11, 24),
          DateTime(2026, 11, 24),
          route: route,
        ),
        isEmpty,
      );
      expect(
        departuresFor(
          DateTime(2026, 11, 25),
          DateTime(2026, 11, 25),
          route: route,
        ).map((d) => d.hour),
        [8, 16],
      );
    });
  });

  group('formatDepartureTime', () {
    test('formats midnight and noon correctly', () {
      expect(formatDepartureTime(DateTime(2026, 1, 1, 0)), '12:00 AM');
      expect(formatDepartureTime(DateTime(2026, 1, 1, 12)), '12:00 PM');
    });

    test('keeps minutes and the correct period', () {
      expect(formatDepartureTime(DateTime(2026, 1, 1, 18, 5)), '6:05 PM');
      expect(formatDepartureTime(DateTime(2026, 1, 1, 9, 45)), '9:45 AM');
    });
  });
}
