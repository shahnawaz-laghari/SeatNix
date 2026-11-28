import 'dart:math';

import 'package:flutter/material.dart' hide Text;

import '../services/active_journey.dart';
import '../services/auth_service.dart';
import '../services/bus_assignment.dart';
import '../services/role_store.dart';
import '../services/departure_schedule.dart';
import '../services/trip_store.dart';
import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.authService, this.isActive = true});

  final AuthService authService;

  /// Only the selected tab animates the bus marker.
  final bool isActive;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  static const _fallbackFrom = 'FET';
  static const _fallbackTo = 'Phatak';
  static const _journeyDuration = Duration(hours: 2);

  late final AnimationController _controller;
  late BusAssignment _bus;
  ActiveJourney? _journey;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    if (widget.isActive) {
      _controller.repeat(reverse: true);
    }
    _bus = generateBusAssignment(Random());
    activeJourney.addListener(_onActiveChanged);
    _refreshJourney();
  }

  @override
  void didUpdateWidget(covariant MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive == oldWidget.isActive) return;
    if (widget.isActive) {
      _controller.repeat(reverse: true);
      // The user may have booked a new trip while this tab was hidden.
      _refreshJourney();
    } else {
      _controller.stop();
    }
  }

  void _onActiveChanged() {
    final journey = activeJourney.value;
    if (journey == null) {
      if (mounted) setState(() => _journey = null);
      return;
    }
    _applyJourney(journey);
  }

  void _applyJourney(ActiveJourney journey) {
    if (!mounted) return;
    setState(() {
      _journey = journey;
      _bus = journey.bus ?? generateBusAssignment(Random());
    });
  }

  Future<void> _refreshJourney() async {
    final active = activeJourney.value;
    if (active != null) {
      _applyJourney(active);
      return;
    }
    // Driver accounts use their registered bus details, not a passenger's
    // last booking, so there is nothing to load from the trips table.
    if (roleController.value == AccountRole.driver) return;
    final userId = AppwriteAuthService.cachedUser?.id;
    if (userId == null) return;
    try {
      final trip = await TripStore.loadLastPayment(userId);
      if (trip == null || !mounted || activeJourney.value != null) return;
      _applyJourney(
        ActiveJourney(
          from: trip.from,
          to: trip.to,
          travelDate: trip.travelDate,
          isPaid: true,
          bus:
              trip.busModel == null ||
                  trip.busPlate == null ||
                  trip.busDriver == null
              ? null
              : BusAssignment(
                  model: trip.busModel!,
                  plate: trip.busPlate!,
                  driver: trip.busDriver!,
                ),
        ),
      );
    } catch (_) {
      // Keep the demo route when there is no saved trip or the backend is off.
    }
  }

  @override
  void dispose() {
    activeJourney.removeListener(_onActiveChanged);
    _controller.dispose();
    super.dispose();
  }

  String get _from => _journey?.from ?? _fallbackFrom;

  String get _to => _journey?.to ?? _fallbackTo;

  static Path routePath(Size size) {
    final start = Offset(size.width * 0.16, size.height * 0.76);
    final end = Offset(size.width * 0.84, size.height * 0.24);
    final control = Offset(size.width * 0.52, size.height * 0.88);
    return Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
  }

  static Offset pointOnRoute(Size size, double progress) {
    final t = progress.clamp(0.0, 1.0);
    final metric = routePath(size).computeMetrics().single;
    final tangent = metric.getTangentForOffset(metric.length * t);
    if (tangent != null) return tangent.position;
    // Floating point rounding can land just past the end of the path.
    return Offset.lerp(
      Offset(size.width * 0.16, size.height * 0.76),
      Offset(size.width * 0.84, size.height * 0.24),
      t,
    )!;
  }

  Widget _mapLabel(BuildContext context, String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: cardBackground(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.fromBorderSide(appCardBorder(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: accentColor(context)),
          const SizedBox(width: 6),
          Text(
            tr(text),
            style: TextStyle(
              color: primaryText(context),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 17, color: accentColor(context)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tr(label),
              style: TextStyle(color: mutedText(context), fontSize: 13),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: primaryText(context),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, double progress) {
    final remaining = _journeyDuration * (1 - progress);
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes % 60;
    final eta = hours > 0
        ? '${hours}h ${minutes.toString().padLeft(2, '0')}m'
        : '${minutes}m';
    final location = progress >= 0.99
        ? tr('Arrived')
        : '${tr('En route')} · ${(progress * 100).round()}%';

    // Driver accounts see their registered name and bus on the live route.
    // Passenger accounts keep the bus assigned at booking time.
    final isDriverAccount = roleController.value == AccountRole.driver;
    final displayModel = isDriverAccount
        ? (roleController.busModel ?? _bus.model)
        : _bus.model;
    final displayPlate = isDriverAccount
        ? (roleController.plateNumber ?? _bus.plate)
        : _bus.plate;
    final displayDriver = isDriverAccount
        ? (AppwriteAuthService.cachedUser?.name ?? _bus.driver)
        : _bus.driver;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Container(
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
            Text(
              tr('Bus location'),
              style: TextStyle(
                color: primaryText(context),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            _detailRow(
              context,
              Icons.place_outlined,
              'Current location',
              location,
            ),
            _detailRow(context, Icons.schedule_rounded, 'Arriving in', eta),
            _detailRow(
              context,
              Icons.directions_bus_outlined,
              'Bus model',
              displayModel,
            ),
            _detailRow(
              context,
              Icons.credit_card_outlined,
              'Number plate',
              displayPlate,
            ),
            _detailRow(context, Icons.person_outline, 'Driver', displayDriver),
            const SizedBox(height: 2),
            Text(
              tr('Live location is simulated'),
              style: TextStyle(color: mutedText(context), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  double get _progress =>
      Curves.easeInOut.transform(_controller.value).clamp(0.0, 1.0);

  DateTime get _departure => _journey?.travelDate ?? DateTime.now();

  DateTime get _arrival => _departure.add(_journeyDuration);

  @override
  Widget build(BuildContext context) {
    final accent = accentColor(context);

    return Scaffold(
      backgroundColor: screenBackground(context),
      appBar: AppBar(
        backgroundColor: screenBackground(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(
          tr('Live route'),
          style: TextStyle(
            color: primaryText(context),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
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
                            tr('Route'),
                            style: TextStyle(
                              color: mutedText(context),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$_from  →  $_to',
                            style: TextStyle(
                              color: primaryText(context),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${formatDepartureTime(_departure)}  →  '
                            '${formatDepartureTime(_arrival)}',
                            style: TextStyle(
                              color: mutedText(context),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 8, color: accent),
                          const SizedBox(width: 6),
                          Text(
                            tr(_journey?.isPaid == true ? 'Live' : 'Selected'),
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(appCardRadius),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = Size(
                        constraints.maxWidth,
                        constraints.maxHeight,
                      );
                      return AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final progress = _progress;
                          final bus = pointOnRoute(size, progress);
                          return Stack(
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _MapPainter(
                                    progress: progress,
                                    accent: accent,
                                    hairline: dividerColor(context),
                                    surface: cardBackground(context),
                                    muted: mutedText(context),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 16,
                                bottom: 16,
                                child: _mapLabel(
                                  context,
                                  _from,
                                  Icons.radio_button_checked,
                                ),
                              ),
                              Positioned(
                                right: 16,
                                top: 16,
                                child: _mapLabel(
                                  context,
                                  _to,
                                  Icons.location_on_outlined,
                                ),
                              ),
                              Positioned(
                                left: bus.dx - 19,
                                top: bus.dy - 19,
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: accent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: accent.withValues(alpha: 0.4),
                                        blurRadius: 16,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.directions_bus_rounded,
                                    color: Colors.white,
                                    size: 19,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return _buildInfoCard(context, _progress);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.progress,
    required this.accent,
    required this.hairline,
    required this.surface,
    required this.muted,
  });

  final double progress;
  final Color accent;
  final Color hairline;
  final Color surface;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = surface);

    final grid = Paint()
      ..color = hairline.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final path = _MapScreenState.routePath(size);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = hairline,
    );

    final metric = path.computeMetrics().single;
    final drawTo = (metric.length * progress.clamp(0.0, 1.0)).clamp(
      0.0,
      metric.length,
    );
    final completed = metric.extractPath(0, drawTo);
    canvas.drawPath(
      completed,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = accent,
    );

    for (final stop in [0.0, 0.5, 1.0]) {
      final point = _MapScreenState.pointOnRoute(size, stop);
      final isEnd = stop == 0 || stop == 1;
      canvas.drawCircle(point, 8, Paint()..color = surface);
      canvas.drawCircle(point, 5, Paint()..color = isEnd ? accent : muted);
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) =>
      old.progress != progress ||
      old.accent != accent ||
      old.surface != surface ||
      old.hairline != hairline;
}
