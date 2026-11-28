import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart' hide Text;

import '../services/bus_assignment.dart';
import '../services/departure_schedule.dart';
import '../services/route_service.dart';
import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';
import 'payment_screen.dart';

const _seatAvailableColor = Color(0xFF9AA0A6);
const _seatFilledColor = Color(0xFF0B57A4);
const _bannerColor = Color(0xFFFCE4E8);
const _bannerTextColor = Color(0xFFD32F2F);

/// Keep the warning legible on the dark banner surface too.
Color _bannerForeground(BuildContext context) =>
    isDarkMode(context) ? const Color(0xFFFFCDD2) : _bannerTextColor;

/// Standard Pakistani bus layout: 10 rows of 4 seats + a back row of 5.
const _seatRows = 10;
const _backRowSeats = 5;
const _totalSeats = _seatRows * 4 + _backRowSeats;

class BusSeatScreen extends StatefulWidget {
  const BusSeatScreen({
    super.key,
    required this.from,
    required this.to,
    required this.travelDate,
  });

  final String from;
  final String to;
  final DateTime travelDate;

  @override
  State<BusSeatScreen> createState() => _BusSeatScreenState();
}

class _BusSeatScreenState extends State<BusSeatScreen> {
  late final List<DateTime> _departures;
  late DateTime _selectedDeparture;
  late Set<String> _filled;
  late BusAssignment _bus;
  final Set<String> _selected = <String>{};
  late Duration _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _departures = departuresFor(
      widget.travelDate,
      DateTime.now(),
      route: findRoute(widget.from, widget.to),
    );
    // A safe placeholder keeps initState valid when there are no departures;
    // build() shows the unavailable message instead of the seat map.
    _selectedDeparture = _departures.isNotEmpty
        ? _departures.first
        : DateTime(
            widget.travelDate.year,
            widget.travelDate.month,
            widget.travelDate.day,
            23,
            59,
          );
    _filled = _generateFilledSeats(_selectedDeparture);
    _bus = generateBusAssignment(Random());
    _remaining = _selectedDeparture.difference(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(
        () => _remaining = _selectedDeparture.difference(DateTime.now()),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Set<String> _generateFilledSeats(DateTime departure) {
    final random = Random(departure.millisecondsSinceEpoch ~/ 60000);
    return {
      for (var seat = 1; seat <= _totalSeats; seat++)
        if (random.nextDouble() < 0.3) '$seat',
    };
  }

  void _selectDeparture(DateTime departure) {
    setState(() {
      _selectedDeparture = departure;
      _filled = _generateFilledSeats(departure);
      _bus = generateBusAssignment(Random());
      _selected.clear();
      _remaining = departure.difference(DateTime.now());
    });
  }

  String get _bannerText {
    if (_remaining.isNegative) {
      return tr('This departure has already left');
    }
    final hours = _remaining.inHours.toString().padLeft(2, '0');
    final minutes = (_remaining.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
    return tr('The remaining time to dispatch {time}', {
      'time': '$hours:$minutes:$seconds',
    });
  }

  int get _availableCount => _totalSeats - _filled.length;

  List<String> get _selectedSeats {
    final seats = _selected.toList()
      ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));
    return seats;
  }

  void _toggleSeat(String seat) {
    if (_remaining.isNegative) return;
    setState(() {
      if (!_selected.add(seat)) {
        _selected.remove(seat);
      }
    });
  }

  void _confirmSeat() {
    if (_remaining.isNegative || _selected.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          from: widget.from,
          to: widget.to,
          seats: _selectedSeats,
          travelDate: _selectedDeparture,
          bus: _bus,
        ),
      ),
    );
  }

  Widget _seat(String seat) {
    final isFilled = _filled.contains(seat);
    final isSelected = _selected.contains(seat);
    final icon = isFilled
        ? Icons.event_seat
        : isSelected
        ? Icons.event_seat_rounded
        : Icons.event_seat_outlined;
    final color = isFilled
        ? _seatFilledColor
        : isSelected
        ? accentColor(context)
        : _seatAvailableColor;
    final background = isFilled
        ? _seatFilledColor.withValues(alpha: 0.14)
        : isSelected
        ? accentColor(context).withValues(alpha: 0.16)
        : subtleFill(context);

    return GestureDetector(
      onTap: isFilled ? null : () => _toggleSeat(seat),
      child: Container(
        width: 46,
        height: 54,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(11),
          border: isSelected
              ? Border.all(color: accentColor(context), width: 1.3)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 1),
            Text(
              seat,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _seatRow(int rowIndex) {
    final first = rowIndex * 4 + 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _seat('$first'),
          _seat('${first + 1}'),
          const SizedBox(width: 30),
          _seat('${first + 2}'),
          _seat('${first + 3}'),
        ],
      ),
    );
  }

  Widget _backRow() {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (var seat = _seatRows * 4 + 1; seat <= _totalSeats; seat++)
            _seat('$seat'),
        ],
      ),
    );
  }

  Widget _frontRow() {
    final tint = accentColor(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 46,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.door_front_door_outlined,
                  size: 20,
                  color: tint,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Entry',
                style: TextStyle(color: mutedText(context), fontSize: 11),
              ),
            ],
          ),
          Row(
            children: [
              Text(
                'Driver',
                style: TextStyle(color: mutedText(context), fontSize: 11),
              ),
              const SizedBox(width: 6),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.directions_bus_rounded,
                  size: 23,
                  color: tint,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendItem(
    String label,
    IconData icon,
    Color color,
    Color background,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: subtleFill(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: primaryText(context),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  TextStyle get _busInfoValueStyle => TextStyle(
    color: primaryText(context),
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  Widget _busInfoRow(IconData icon, String label, Widget value) {
    final tint = accentColor(context);
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17, color: tint),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(color: mutedText(context), fontSize: 11),
              ),
              const SizedBox(height: 2),
              value,
            ],
          ),
        ),
      ],
    );
  }

  Widget _busInfoCard() {
    final tint = accentColor(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBackground(context),
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.fromBorderSide(appCardBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.directions_bus_rounded, size: 18, color: tint),
              const SizedBox(width: 8),
              Text(
                tr('Bus details'),
                style: TextStyle(
                  color: primaryText(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  tr('Sample'),
                  style: TextStyle(
                    color: tint,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            tr('Sample bus details'),
            style: TextStyle(color: mutedText(context), fontSize: 11),
          ),
          const SizedBox(height: 12),
          _busInfoRow(
            Icons.directions_bus_outlined,
            tr('Bus model'),
            Text(_bus.model, style: _busInfoValueStyle),
          ),
          const SizedBox(height: 10),
          _busInfoRow(
            Icons.credit_card_outlined,
            tr('Number plate'),
            Text(
              _bus.plate,
              style: _busInfoValueStyle.copyWith(letterSpacing: 1),
            ),
          ),
          const SizedBox(height: 10),
          _busInfoRow(
            Icons.person_outline,
            tr('Driver'),
            Text(_bus.driver, style: _busInfoValueStyle),
          ),
        ],
      ),
    );
  }

  Widget _departureChip(DateTime departure) {
    final selected = departure == _selectedDeparture;
    return ChoiceChip(
      label: Text(formatDepartureTime(departure)),
      selected: selected,
      onSelected: (_) => _selectDeparture(departure),
      showCheckmark: false,
      selectedColor: accentColor(context),
      backgroundColor: screenBackground(context),
      side: BorderSide(
        color: selected ? accentColor(context) : dividerColor(context),
      ),
      labelStyle: TextStyle(
        color: selected ? buttonTextColor(context) : primaryText(context),
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _unavailableView(String message, {NextService? next, String? detail}) {
    return Scaffold(
      backgroundColor: screenBackground(context),
      appBar: AppBar(
        backgroundColor: screenBackground(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            directionalBackIcon(context),
            textDirection: TextDirection.ltr,
            color: primaryText(context),
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Route unavailable',
          style: TextStyle(
            color: primaryText(context),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(appCardRadius),
                ),
                child: Icon(
                  Icons.directions_bus_outlined,
                  size: 32,
                  color: Colors.redAccent,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                tr(message, {'from': widget.from, 'to': widget.to}),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: primaryText(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
              if (detail != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardBackground(context),
                    borderRadius: BorderRadius.circular(appCardRadius),
                    border: Border.fromBorderSide(appCardBorder(context)),
                  ),
                  child: Text(
                    detail,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: mutedText(context),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(directionalBackIcon(context), size: 18),
                    label: Text(tr('Back to search')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: primaryText(context),
                      side: BorderSide(color: dividerColor(context)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(appButtonRadius),
                      ),
                    ),
                  ),
                  if (next != null)
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => BusSeatScreen(
                              from: widget.from,
                              to: widget.to,
                              travelDate: next.date,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.event_available_rounded, size: 18),
                      label: Text(tr('View next service')),
                      style: FilledButton.styleFrom(
                        backgroundColor: accentColor(context),
                        foregroundColor: buttonTextColor(context),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(appButtonRadius),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final routeError = routeValidationError(widget.from, widget.to);
    if (routeError != null) {
      final destinations = destinationsFrom(widget.from);
      final detail = destinations.isNotEmpty
          ? tr('Buses from {from} also go to {cities}.', {
              'from': widget.from,
              'cities': destinations.take(4).join(', '),
            })
          : tr('No scheduled service from {from}.', {'from': widget.from});
      return _unavailableView(routeError, detail: detail);
    }
    final now = DateTime.now();
    final route = findRoute(widget.from, widget.to);
    if (route?.suspended == true &&
        !hasServiceNow(widget.from, widget.to, now: now)) {
      final next = nextServiceFor(
        widget.from,
        widget.to,
        fromDate: widget.travelDate,
        now: now,
      );
      final detail = next != null
          ? tr('Service resumes: {date} at {time}', {
              'date': formatServiceDate(next.date),
              'time': formatDepartureTime(next.time),
            })
          : tr('No scheduled service');
      return _unavailableView(
        'No service available right now',
        next: next,
        detail: detail,
      );
    }
    if (_departures.isEmpty) {
      final next = nextServiceFor(
        widget.from,
        widget.to,
        fromDate: widget.travelDate,
      );
      final detail = next != null
          ? tr('Next service: {date} at {time}', {
              'date': formatServiceDate(next.date),
              'time': formatDepartureTime(next.time),
            })
          : tr('No scheduled service');
      return _unavailableView(
        'No buses on this date',
        next: next,
        detail: detail,
      );
    }

    return Scaffold(
      backgroundColor: screenBackground(context),
      appBar: AppBar(
        backgroundColor: screenBackground(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            directionalBackIcon(context),
            textDirection: TextDirection.ltr,
            color: primaryText(context),
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Select Seat',
          style: TextStyle(
            color: primaryText(context),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: isDarkMode(context)
                            ? const Color(0xFF3A2024)
                            : _bannerColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.schedule,
                            color: _bannerForeground(context),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _bannerText,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _bannerForeground(context),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBackground(context),
                        borderRadius: BorderRadius.circular(appCardRadius),
                        border: Border.fromBorderSide(appCardBorder(context)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${widget.from} to ${widget.to}',
                                  style: TextStyle(
                                    color: primaryText(context),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  tr('General  •  {count} seats available', {
                                    'count': '$_availableCount',
                                  }),
                                  style: TextStyle(
                                    color: mutedText(context),
                                    fontSize: 13,
                                  ),
                                ),
                                if (_selected.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    tr('Selected: {seats}', {
                                      'seats': _selectedSeats.join(', '),
                                    }),
                                    style: TextStyle(
                                      color: accentColor(context),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Icon(Icons.check_circle, color: accentColor(context)),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: _busInfoCard(),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        'Departure time',
                        style: TextStyle(
                          color: primaryText(context),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _departures.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, index) =>
                          Center(child: _departureChip(_departures[index])),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _legendItem(
                          'Available',
                          Icons.event_seat_outlined,
                          _seatAvailableColor,
                          subtleFill(context),
                        ),
                        _legendItem(
                          'Selected',
                          Icons.event_seat_rounded,
                          accentColor(context),
                          accentColor(context).withValues(alpha: 0.16),
                        ),
                        _legendItem(
                          'Filled',
                          Icons.event_seat,
                          _seatFilledColor,
                          _seatFilledColor.withValues(alpha: 0.14),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      decoration: BoxDecoration(
                        color: cardBackground(context),
                        border: Border.fromBorderSide(appCardBorder(context)),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          _frontRow(),
                          Divider(height: 1, color: dividerColor(context)),
                          const SizedBox(height: 8),
                          for (var row = 0; row < _seatRows; row++)
                            _seatRow(row),
                          _backRow(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: dividerColor(context))),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _selected.isEmpty ? null : _confirmSeat,
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor(context),
                    foregroundColor: buttonTextColor(context),
                    disabledBackgroundColor: accentColor(context)
                        .withValues(alpha: 0.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(appButtonRadius),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _selected.isEmpty
                            ? Icons.event_seat_outlined
                            : Icons.arrow_forward_rounded,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _selected.isEmpty
                            ? tr('Select seats')
                            : tr('Continue ({count})', {
                                'count': '${_selected.length}',
                              }),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
