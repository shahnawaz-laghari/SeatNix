import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:seatnix/models/trip.dart';

Trip _sampleTrip() => Trip(
  reference: 'AB12CD34',
  from: 'Badin',
  to: 'Dadu',
  seat: '3, 4',
  travelDate: DateTime(2026, 12, 1, 18),
  total: 400,
  paymentMethod: 'EasyPaisa',
  paymentDetail: '+923001234567',
  paidAt: DateTime(2026, 11, 28, 12),
  busModel: 'Volvo 9700',
  busPlate: 'GD-4891',
  busDriver: 'Arif Sheikh',
);

void main() {
  test('bus details survive local storage', () {
    final trip = _sampleTrip();
    final restored = Trip.fromJson(
      jsonDecode(jsonEncode(trip.toJson())) as Map<String, dynamic>,
    );

    expect(restored.busModel, 'Volvo 9700');
    expect(restored.busPlate, 'GD-4891');
    expect(restored.busDriver, 'Arif Sheikh');
  });

  test('bus details are excluded from Appwrite row data', () {
    final remote = _sampleTrip().toRemoteJson();

    expect(remote.containsKey('busModel'), isFalse);
    expect(remote.containsKey('busPlate'), isFalse);
    expect(remote.containsKey('busDriver'), isFalse);
    expect(remote['reference'], 'AB12CD34');
  });

  test('older trips without bus details still load', () {
    final old = Map<String, dynamic>.from(_sampleTrip().toRemoteJson());
    final trip = Trip.fromJson(old);

    expect(trip.busModel, isNull);
    expect(trip.busPlate, isNull);
    expect(trip.busDriver, isNull);
  });
}
