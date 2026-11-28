import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;

import '../widgets/localized_text.dart';

import '../services/active_journey.dart';
import '../services/auth_service.dart';
import '../widgets/auth_style.dart';
import '../widgets/location_picker.dart';
import '../services/departure_schedule.dart';
import '../services/route_service.dart';
import 'bus_seat_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

const _cardCream = Color(0xFFFDF3E2);
const _journeyBlue = Color(0xFF0B57A4);
const _greetingPink = Color(0xFFB0475C);

Color _greetingColor(BuildContext context) =>
    isDarkMode(context) ? const Color(0xFFF48FB1) : _greetingPink;

class _Journey {
  const _Journey({
    required this.title,
    required this.from,
    required this.to,
    required this.time,
    required this.date,
  });

  final String title;
  final String from;
  final String to;
  final String time;
  final String date;
}

/// Sample journeys always shown a few days ahead of the current date.
List<_Journey> _upcomingJourneys() {
  final now = DateTime.now();
  String dateIn(int days) {
    final date = DateTime(now.year, now.month, now.day + days);
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }

  return [
    _Journey(
      title: 'Bus terminal 1',
      from: 'FET',
      to: 'Phatak',
      time: '11 AM',
      date: dateIn(1),
    ),
    _Journey(
      title: 'Bus terminal 2',
      from: 'Hyderabad',
      to: 'Jamshoro',
      time: '2 PM',
      date: dateIn(2),
    ),
    _Journey(
      title: 'Bus terminal 3',
      from: 'FET',
      to: 'Kotri',
      time: '9 AM',
      date: dateIn(3),
    ),
  ];
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _fromLocation;
  String? _toLocation;
  int _selectedDay = 0;
  DateTime? _otherDate;
  Uint8List? _avatarBytes;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
  }

  Future<void> _loadAvatar() async {
    try {
      final bytes = await widget.authService.currentAvatar();
      if (!mounted || identical(_avatarBytes, bytes)) return;
      setState(() => _avatarBytes = bytes);
    } on AuthException {
      // Keep the initials placeholder when an avatar is unavailable.
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _comingSoon(String feature) {
    _showMessage(tr('{feature} is coming soon.', {'feature': tr(feature)}));
  }

  DateTime get _selectedTravelDate {
    final now = DateTime.now();
    switch (_selectedDay) {
      case 1:
        return DateTime(now.year, now.month, now.day + 1);
      case 2:
        return _otherDate ?? DateTime(now.year, now.month, now.day + 1);
      default:
        return DateTime(now.year, now.month, now.day);
    }
  }

  String _shortDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}';
  }

  Future<void> _pickOtherDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final appTheme = Theme.of(context);
    final pickerTheme = DatePickerThemeData(
      backgroundColor: cardBackground(context),
      headerBackgroundColor: accentColor(context),
      headerForegroundColor: buttonTextColor(context),
      dividerColor: dividerColor(context),
      dayStyle: TextStyle(color: primaryText(context)),
      weekdayStyle: TextStyle(
        color: mutedText(context),
        fontWeight: FontWeight.w700,
      ),
      dayForegroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) {
          return buttonTextColor(context);
        }
        if (states.contains(WidgetState.disabled)) {
          return mutedText(context).withValues(alpha: 0.4);
        }
        return primaryText(context);
      }),
      dayBackgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) return accentColor(context);
        return null;
      }),
      todayForegroundColor: WidgetStateProperty.all(accentColor(context)),
      todayBackgroundColor: WidgetStateProperty.all(Colors.transparent),
      cancelButtonStyle: TextButton.styleFrom(
        foregroundColor: mutedText(context),
      ),
      confirmButtonStyle: TextButton.styleFrom(
        foregroundColor: accentColor(context),
      ),
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: _otherDate ?? today.add(const Duration(days: 2)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      builder: (context, child) => Theme(
        data: appTheme.copyWith(
          colorScheme: appTheme.colorScheme.copyWith(
            primary: accentColor(context),
            onPrimary: buttonTextColor(context),
            surface: cardBackground(context),
            onSurface: primaryText(context),
          ),
          datePickerTheme: pickerTheme,
          canvasColor: cardBackground(context),
        ),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _otherDate = picked;
      _selectedDay = 2;
    });
  }

  void _openSeatSelection() {
    final from = _fromLocation ?? '';
    final to = _toLocation ?? '';
    final day = _selectedTravelDate;
    final now = DateTime.now();
    final route = findRoute(from, to);

    // Validate at the search boundary so unsupported or identical routes never
    // reach the seat/payment flow.
    final routeError = routeValidationError(from, to);
    if (routeError != null) {
      final destinations = destinationsFrom(from);
      final detail = destinations.isNotEmpty
          ? tr('Buses from {from} also go to {cities}.', {
              'from': from,
              'cities': destinations.take(4).join(', '),
            })
          : tr('No scheduled service from {from}.', {'from': from});
      _showServiceNotice(
        title: tr(routeError, {'from': from, 'to': to}),
        detail: detail,
      );
      return;
    }

    // Three demo routes are temporarily paused; tell the user exactly when
    // service returns instead of silently treating them as unavailable.
    if (route?.suspended == true && !hasServiceNow(from, to, now: now)) {
      final next = nextServiceFor(from, to, fromDate: day, now: now);
      _showServiceNotice(
        title: tr('No service available right now'),
        detail: next != null
            ? tr('Service resumes: {date} at {time}', {
                'date': formatServiceDate(next.date),
                'time': formatDepartureTime(next.time),
              })
            : tr('No scheduled service'),
        next: next,
      );
      return;
    }

    if (departuresFor(day, now, route: route).isEmpty) {
      final next = nextServiceFor(from, to, fromDate: day, now: now);
      _showServiceNotice(
        title: tr('No buses on this date'),
        detail: next != null
            ? tr('Next service: {date} at {time}', {
                'date': formatServiceDate(next.date),
                'time': formatDepartureTime(next.time),
              })
            : tr('No scheduled service'),
        next: next,
      );
      return;
    }
    _openSeatScreenForDate(day);
  }

  void _openSeatScreenForDate(DateTime day) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BusSeatScreen(
          from: _fromLocation ?? '',
          to: _toLocation ?? '',
          travelDate: day,
        ),
      ),
    );
  }

  Future<void> _showServiceNotice({
    required String title,
    required String detail,
    NextService? next,
  }) async {
    final viewNext = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardBackground(dialogContext),
        title: Row(
          children: [
            Icon(
              Icons.directions_bus_outlined,
              color: accentColor(dialogContext),
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: primaryText(dialogContext),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          detail,
          style: TextStyle(
            color: mutedText(dialogContext),
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(tr('Close')),
          ),
          if (next != null)
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(tr('View next service')),
            ),
        ],
      ),
    );

    if (viewNext != true || next == null || !mounted) return;
    setState(() {
      _otherDate = next.date;
      _selectedDay = 2;
    });
    _openSeatScreenForDate(next.date);
  }

  void _setFrom(String? value) {
    setState(() => _fromLocation = value);
    _syncActiveRoute();
  }

  void _setTo(String? value) {
    setState(() => _toLocation = value);
    _syncActiveRoute();
  }

  void _syncActiveRoute() {
    final from = _fromLocation;
    final to = _toLocation;
    if (from != null && to != null && from.isNotEmpty && to.isNotEmpty) {
      selectActiveRoute(from, to);
    }
  }

  void _swapLocations() {
    setState(() {
      final from = _fromLocation;
      _fromLocation = _toLocation;
      _toLocation = from;
    });
    _syncActiveRoute();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return letters.isEmpty ? '?' : letters;
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(authService: widget.authService),
      ),
    );
    if (mounted) await _loadAvatar();
  }

  void _openNotifications() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final user = AppwriteAuthService.cachedUser;
    final name = user?.name ?? 'there';

    return Scaffold(
      backgroundColor: screenBackground(context),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                children: [
                  _buildHeader(name, _avatarBytes),
                  const SizedBox(height: 24),
                  _buildSearchCard(),
                  const SizedBox(height: 28),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.event_note_rounded,
                          size: 19,
                          color: primaryText(context),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Upcoming Journey',
                          style: TextStyle(
                            color: primaryText(context),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final journey in _upcomingJourneys())
                    _JourneyCard(
                      journey: journey,
                      onTap: () => _comingSoon('Journey details'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String name, Uint8List? avatarBytes) {
    final initials = Text(
      _initials(name),
      style: const TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.w800,
      ),
    );

    return Row(
      children: [
        GestureDetector(
          onTap: _openProfile,
          child: Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: _journeyBlue,
              shape: BoxShape.circle,
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: avatarBytes == null
                ? initials
                : RepaintBoundary(
                    child: Image.memory(
                      avatarBytes,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => initials,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Hello, {name}', {'name': name}),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: primaryText(context),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Where do you want to go?',
                style: TextStyle(color: _greetingColor(context), fontSize: 13),
              ),
            ],
          ),
        ),
        Material(
          color: subtleFill(context),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _openNotifications,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.notifications_none_rounded,
                color: primaryText(context),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accentColor(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Column(
                children: [
                  _LocationDropdown(
                    value: _fromLocation,
                    hint: 'Boarding from',
                    icon: Icons.radio_button_checked,
                    onChanged: _setFrom,
                  ),
                  const SizedBox(height: 8),
                  _LocationDropdown(
                    value: _toLocation,
                    hint: 'To destination',
                    icon: Icons.location_on_outlined,
                    onChanged: _setTo,
                  ),
                ],
              ),
              Positioned.directional(
                textDirection: Directionality.of(context),
                end: 12,
                top: 38,
                child: Material(
                  color: authTextColor,
                  shape: CircleBorder(
                    side: BorderSide(color: accentColor(context), width: 3),
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _swapLocations,
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.swap_vert,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DayChip(
                  label: 'Today',
                  selected: _selectedDay == 0,
                  onTap: () => setState(() => _selectedDay = 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DayChip(
                  label: 'Tomorrow',
                  selected: _selectedDay == 1,
                  onTap: () => setState(() => _selectedDay = 1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DayChip(
                  label: _otherDate == null ? 'Other' : _shortDate(_otherDate!),
                  icon: Icons.calendar_today_outlined,
                  selected: _selectedDay == 2,
                  onTap: _pickOtherDate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _openSeatSelection,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                disabledForegroundColor: Colors.black.withValues(alpha: 0.6),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_rounded, size: 20),
                  SizedBox(width: 8),
                  Text('Find Buses'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationDropdown extends StatelessWidget {
  const _LocationDropdown({
    required this.value,
    required this.hint,
    required this.icon,
    required this.onChanged,
  });

  final String? value;
  final String hint;
  final IconData icon;
  final ValueChanged<String?> onChanged;

  Future<void> _pickLocation(BuildContext context) async {
    final picked = await showLocationPicker(
      context: context,
      title: hint,
      selected: value,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final selected = value;
    return Material(
      color: _cardCream,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _pickLocation(context),
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(icon, color: authTextColor, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    selected == null ? tr(hint) : tr(selected),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected == null ? authMutedColor : authTextColor,
                      fontSize: 15,
                      fontWeight: selected == null
                          ? FontWeight.w400
                          : FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: authTextColor,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? authTextColor : Colors.white;
    return Material(
      color: selected ? Colors.white : Colors.transparent,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? Colors.white : _cardCream,
          width: 1.2,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: foreground),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({required this.journey, required this.onTap});

  final _Journey journey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(color: mutedText(context), fontSize: 14);
    final valueStyle = TextStyle(
      color: primaryText(context),
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: cardBackground(context),
          borderRadius: BorderRadius.circular(appCardRadius),
          border: Border.fromBorderSide(appCardBorder(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              // Keep the price panel on the same physical side in both locales.
              textDirection: TextDirection.ltr,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          journey.title,
                          style: TextStyle(
                            color: primaryText(context),
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            SizedBox(
                              width: 72,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.radio_button_checked,
                                    size: 12,
                                    color: accentColor(context),
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'From',
                                      style: labelStyle,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Text(journey.from, style: valueStyle),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            SizedBox(
                              width: 72,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    size: 13,
                                    color: accentColor(context),
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'To',
                                      style: labelStyle,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Text(journey.to, style: valueStyle),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: 130,
                  color: _journeyBlue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: Colors.white70,
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'departure time',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        journey.time,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        journey.date,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
