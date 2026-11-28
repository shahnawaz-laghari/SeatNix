const _months = [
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

String formatShortDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${(date.year % 100).toString().padLeft(2, '0')}';
}

String formatLongDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')} '
      '${_months[date.month - 1]} ${date.year}';
}

class Trip {
  const Trip({
    required this.reference,
    required this.from,
    required this.to,
    required this.seat,
    required this.travelDate,
    required this.total,
    required this.paymentMethod,
    required this.paymentDetail,
    required this.paidAt,
    this.busModel,
    this.busPlate,
    this.busDriver,
  });

  final String reference;
  final String from;
  final String to;
  final String seat;
  final DateTime travelDate;
  final int total;
  final String paymentMethod;
  final String paymentDetail;
  final DateTime paidAt;

  /// Bus assigned during booking. Optional so older saved trips still load.
  final String? busModel;
  final String? busPlate;
  final String? busDriver;

  Map<String, dynamic> toJson() => {
    'reference': reference,
    'from': from,
    'to': to,
    'seat': seat,
    'travelDate': travelDate.toIso8601String(),
    'total': total,
    'paymentMethod': paymentMethod,
    'paymentDetail': paymentDetail,
    'paidAt': paidAt.toIso8601String(),
    if (busModel != null) 'busModel': busModel,
    if (busPlate != null) 'busPlate': busPlate,
    if (busDriver != null) 'busDriver': busDriver,
  };

  /// Appwrite's trips table has a fixed schema, so bus details are kept in the
  /// on-device copy only.
  Map<String, dynamic> toRemoteJson() {
    final json = toJson()
      ..remove('busModel')
      ..remove('busPlate')
      ..remove('busDriver');
    return json;
  }

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
    reference: json['reference'] as String? ?? '',
    from: json['from'] as String? ?? '',
    to: json['to'] as String? ?? '',
    seat: json['seat'] as String? ?? '',
    travelDate:
        DateTime.tryParse(json['travelDate'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    total: (json['total'] as num?)?.toInt() ?? 0,
    paymentMethod: json['paymentMethod'] as String? ?? '',
    paymentDetail: json['paymentDetail'] as String? ?? '',
    paidAt:
        DateTime.tryParse(json['paidAt'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    busModel: json['busModel'] as String?,
    busPlate: json['busPlate'] as String?,
    busDriver: json['busDriver'] as String?,
  );
}
