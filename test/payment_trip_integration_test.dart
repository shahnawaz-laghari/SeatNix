import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:seatnix/screens/payment_screen.dart';
import 'package:seatnix/screens/success_screen.dart';
import 'package:seatnix/services/active_journey.dart';
import 'package:seatnix/services/appwrite_backend.dart';
import 'package:seatnix/services/auth_service.dart';
import 'package:seatnix/services/bus_assignment.dart';
import 'package:seatnix/services/trip_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppwriteBackend.remoteDisabled = true;
    activeJourney.value = null;
    AppwriteAuthService.cachedUser = const SeatNixUser(
      id: 'u1',
      name: 'Derwesh',
      email: 'user@example.com',
      phoneNumber: '+923001234567',
      emailVerified: true,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
  });

  testWidgets('payment saves a trip and publishes it as the active journey', (
    tester,
  ) async {
    final bus = sampleBusAssignment;
    await tester.pumpWidget(
      MaterialApp(
        home: PaymentScreen(
          from: 'FET',
          to: 'Phatak',
          seats: const ['3', '4'],
          travelDate: DateTime.now().add(const Duration(days: 1)),
          bus: bus,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pay Now'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 500));

    final trips = await TripStore.load('u1');
    expect(trips, hasLength(1));
    expect(trips.first.from, 'FET');
    expect(trips.first.to, 'Phatak');
    expect(trips.first.total, 400);
    expect(trips.first.busPlate, bus.plate);

    expect(activeJourney.value, isNotNull);
    expect(activeJourney.value!.isPaid, isTrue);
    expect(activeJourney.value!.bus?.plate, bus.plate);
    expect(find.byType(SuccessScreen), findsOneWidget);
  });
}
