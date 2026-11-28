import 'package:flutter/foundation.dart';

import '../models/trip.dart';
import 'bus_assignment.dart';

/// The route the user is currently looking at, kept in one place so the Home
/// form, payment flow and live-route tab always agree.
class ActiveJourney {
  const ActiveJourney({
    required this.from,
    required this.to,
    this.travelDate,
    this.bus,
    this.isPaid = false,
  });

  final String from;
  final String to;
  final DateTime? travelDate;
  final BusAssignment? bus;
  final bool isPaid;
}

final ValueNotifier<ActiveJourney?> activeJourney =
    ValueNotifier<ActiveJourney?>(null);

void selectActiveRoute(String from, String to) {
  final current = activeJourney.value;
  if (current != null &&
      current.from == from &&
      current.to == to &&
      !current.isPaid) {
    return;
  }
  activeJourney.value = ActiveJourney(from: from, to: to);
}

void resetActiveJourney() => activeJourney.value = null;

void setActivePaidTrip(Trip trip) {
  activeJourney.value = ActiveJourney(
    from: trip.from,
    to: trip.to,
    travelDate: trip.travelDate,
    bus:
        trip.busModel == null || trip.busPlate == null || trip.busDriver == null
        ? null
        : BusAssignment(
            model: trip.busModel!,
            plate: trip.busPlate!,
            driver: trip.busDriver!,
          ),
    isPaid: true,
  );
}
