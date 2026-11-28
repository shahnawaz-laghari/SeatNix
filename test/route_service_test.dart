import 'package:flutter_test/flutter_test.dart';

import 'package:seatnix/services/departure_schedule.dart';
import 'package:seatnix/services/route_service.dart';

void main() {
  group('route availability', () {
    test('accepts a route ignoring case and extra spaces', () {
      expect(routeValidationError('  fet ', 'PHATAK'), isNull);
      expect(isSupportedRoute('fet', 'phatak'), isTrue);
    });

    test('supports the return direction', () {
      expect(routeValidationError('Phatak', 'FET'), isNull);
    });

    test('rejects the same boarding point and destination', () {
      expect(
        routeValidationError(' FET ', 'fet'),
        'Boarding and destination cannot be the same.',
      );
    });

    test('all city pairs are bookable except the three demo suspensions', () {
      for (final city in sindhCities) {
        expect(supportedLocations, contains(city), reason: city);
      }
      for (final pair in [
        ('FET', 'Phatak'),
        ('Karachi', 'Hyderabad'),
        ('Thatta', 'Sukkur'),
        ('Sukkur', 'Ghotki'),
      ]) {
        expect(isSupportedRoute(pair.$1, pair.$2), isTrue, reason: '$pair');
      }

      final now = nextResumeTime(DateTime.now())
          .subtract(const Duration(days: 1));
      for (final pair in [
        ('Karachi', 'Thatta'),
        ('Thatta', 'Karachi'),
        ('Hyderabad', 'Mirpurkhas'),
        ('Sukkur', 'Ghotki'),
      ]) {
        expect(
          hasServiceNow(pair.$1, pair.$2, now: now),
          isFalse,
          reason: '$pair',
        );
      }
      expect(hasServiceNow('Karachi', 'Hyderabad', now: now), isTrue);
    });

    test('rejects locations outside the catalogue', () {
      expect(
        routeValidationError('FET', 'Lahore'),
        'No service available from {from} to {to}. Choose another route.',
      );
    });

    test('rejects empty input', () {
      expect(
        routeValidationError('', 'FET'),
        'Please select your boarding point and destination.',
      );
    });
  });

  group('next service', () {
    test('suspended route reports when service resumes', () {
      final resume = nextResumeTime(DateTime.now());
      final next = nextServiceFor(
        'Karachi',
        'Thatta',
        now: resume.subtract(const Duration(days: 1)),
      );

      expect(next!.date, DateTime(resume.year, resume.month, resume.day));
      expect(next.time.hour, 6);
    });

    test('suspended route is bookable after service resumes', () {
      final resume = nextResumeTime(DateTime.now());
      final next = nextServiceFor(
        'Karachi',
        'Thatta',
        now: resume.add(const Duration(days: 1, hours: 2)),
      );

      expect(next!.date.day, resume.day + 1);
      expect(next.time.hour, 10);
    });

    test('normal route finds the next departure of the day', () {
      final next = nextServiceFor(
        'FET',
        'Phatak',
        fromDate: DateTime(2026, 11, 23),
        now: DateTime(2026, 11, 23, 8),
      );

      expect(next!.date.day, 23);
      expect(next.time.hour, 10);
    });

    test('suggestions exclude suspended routes', () {
      expect(destinationsFrom('FET'), contains('Phatak'));
      expect(destinationsFrom('FET'), contains('Kotri'));
      expect(destinationsFrom('Karachi'), isNot(contains('Thatta')));
    });
  });

  group('timetable', () {
    test('suspended route has no departures until service resumes', () {
      final route = findRoute('Karachi', 'Thatta')!;
      final resume = nextResumeTime(DateTime.now());
      final before = resume.subtract(const Duration(days: 1));
      final after = resume.add(const Duration(days: 1));
      expect(
        departuresFor(
          DateTime(before.year, before.month, before.day),
          before,
          route: route,
        ),
        isEmpty,
      );
      expect(
        departuresFor(
          DateTime(after.year, after.month, after.day),
          DateTime(after.year, after.month, after.day),
          route: route,
        ),
        hasLength(5),
      );
    });
  });
}
