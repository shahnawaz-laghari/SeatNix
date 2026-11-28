import 'package:flutter_test/flutter_test.dart';

import 'package:seatnix/models/trip.dart';

Trip _trip(DateTime travelDate) => Trip(
  reference: 'AB12CD34',
  from: 'FET',
  to: 'Phatak',
  seat: '1, 2',
  travelDate: travelDate,
  total: 400,
  paymentMethod: 'EasyPaisa',
  paymentDetail: '+923001234567',
  paidAt: DateTime(2026, 11, 28, 12),
);

void main() {
  test('short and long dates are formatted with zero padding', () {
    expect(formatShortDate(DateTime(2026, 11, 5)), '05/11/26');
    expect(formatLongDate(DateTime(2026, 11, 5)), '05 Nov 2026');
  });

  test('trip JSON round-trips every core field', () {
    final trip = _trip(DateTime(2026, 12, 1, 18));
    final restored = Trip.fromJson(trip.toJson());

    expect(restored.reference, 'AB12CD34');
    expect(restored.from, 'FET');
    expect(restored.to, 'Phatak');
    expect(restored.seat, '1, 2');
    expect(restored.travelDate, DateTime(2026, 12, 1, 18));
    expect(restored.total, 400);
    expect(restored.paymentMethod, 'EasyPaisa');
    expect(restored.paymentDetail, '+923001234567');
    expect(restored.paidAt, DateTime(2026, 11, 28, 12));
  });
}
