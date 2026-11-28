import 'dart:math';

/// A fixed sample assignment for screenshots and previews.
const sampleBusAssignment = BusAssignment(
  model: 'Volvo 9700',
  plate: 'GS-5975',
  driver: 'Abdul Rehman',
);

/// Sample bus and crew details shown on the seat screen.
///
/// This is demo data only — no real vehicle is assigned to a booking.
class BusAssignment {
  const BusAssignment({
    required this.model,
    required this.plate,
    required this.driver,
  });

  final String model;
  final String plate;
  final String driver;
}

const _busModels = [
  'Yutong ZK6122H9',
  'Higer KLQ6119',
  'King Long XMQ6129',
  'Scania K410',
  'Mercedes-Benz Conecto',
  'Volvo 9700',
];

// Registration prefixes used by Sindh.
const _plateCodes = ['GK', 'GD', 'GS', 'GL', 'GT'];

const _driverNames = [
  'Muhammad Aslam',
  'Abdul Rehman',
  'Sajid Hussain',
  'Rizwan Ali',
  'Naveed Ahmed',
  'Faisal Mehmood',
  'Arif Sheikh',
  'Zafar Iqbal',
];

/// Builds a fresh sample assignment. Pass a seeded [Random] for tests.
BusAssignment generateBusAssignment(Random random) {
  return BusAssignment(
    model: _busModels[random.nextInt(_busModels.length)],
    plate:
        '${_plateCodes[random.nextInt(_plateCodes.length)]}-'
        '${1000 + random.nextInt(9000)}',
    driver: _driverNames[random.nextInt(_driverNames.length)],
  );
}
