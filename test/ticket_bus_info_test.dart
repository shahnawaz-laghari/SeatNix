import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seatnix/screens/ticket_screen.dart';
import 'package:seatnix/services/bus_assignment.dart';

void main() {
  testWidgets('e-ticket shows bus model, number plate and driver', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TicketScreen(
          bookingId: 'AB12CD34',
          from: 'FET',
          to: 'Phatak',
          seat: '3, 4',
          travelDate: DateTime(2026, 11, 29, 18),
          paymentMethod: 'EasyPaisa',
          bus: sampleBusAssignment,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bus model'), findsOneWidget);
    expect(find.text(sampleBusAssignment.model), findsOneWidget);
    expect(find.text('Number plate'), findsOneWidget);
    expect(find.text(sampleBusAssignment.plate), findsOneWidget);
    expect(find.text('Driver'), findsOneWidget);
    expect(find.text(sampleBusAssignment.driver), findsOneWidget);
  });
}
