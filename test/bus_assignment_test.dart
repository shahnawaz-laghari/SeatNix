import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:seatnix/services/bus_assignment.dart';

void main() {
  test('sample assignment contains model, Sindh plate and driver', () {
    final assignment = generateBusAssignment(Random(1));

    expect(assignment.model, isNotEmpty);
    expect(assignment.plate, matches(RegExp(r'^[A-Z]{2}-[1-9][0-9]{3}$')));
    expect(assignment.driver, isNotEmpty);
  });

  test('assignments vary between runs', () {
    final assignments = List.generate(
      12,
      (seed) => generateBusAssignment(Random(seed)),
    );

    expect(assignments.map((a) => a.plate).toSet().length, greaterThan(1));
    expect(assignments.map((a) => a.model).toSet().length, greaterThan(1));
    expect(assignments.map((a) => a.driver).toSet().length, greaterThan(1));
  });
}
