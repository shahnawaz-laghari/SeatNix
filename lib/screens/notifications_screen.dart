import 'package:flutter/material.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/trip.dart';
import '../services/auth_service.dart';
import '../services/trip_store.dart';
import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  static const _dismissedKey = 'dismissed_app_notifications';

  late final TabController _tabController;
  List<Trip>? _trips;
  final Set<String> _selected = <String>{};
  final Set<String> _dismissed = <String>{};
  bool _selecting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadTransactions();
    _loadDismissed();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String get _dismissedStorageKey =>
      '$_dismissedKey(${AppwriteAuthService.cachedUser?.id ?? 'guest'})';

  Future<void> _loadTransactions() async {
    final userId = AppwriteAuthService.cachedUser?.id;
    try {
      final trips = userId == null ? <Trip>[] : await TripStore.load(userId);
      if (mounted) setState(() => _trips = trips);
    } catch (_) {
      if (mounted) setState(() => _trips = <Trip>[]);
    }
  }

  Future<void> _loadDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_dismissedStorageKey) ?? const <String>[];
    if (mounted) setState(() => _dismissed.addAll(saved));
  }

  Future<void> _saveDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_dismissedStorageKey, _dismissed.toList());
  }

  List<_NotificationItem> get _appNotifications => [
    _NotificationItem(
      id: 'welcome',
      title: 'Welcome to SeatNix',
      message: 'Choose your route and seat to plan your next trip.',
      time: 'Getting started',
      icon: Icons.directions_bus_outlined,
      color: accentColor(context),
      isTransaction: false,
    ),
    _NotificationItem(
      id: 'tickets_tip',
      title: 'Your tickets are easy to find',
      message: 'View your saved tickets and travel history from your profile.',
      time: 'SeatNix update',
      icon: Icons.confirmation_number_outlined,
      color: const Color(0xFF42A5F5),
      isTransaction: false,
    ),
  ].where((item) => !_dismissed.contains(item.id)).toList();

  List<_NotificationItem> get _transactionNotifications => [
    for (final trip in _trips ?? const <Trip>[])
      _NotificationItem(
        id: trip.reference,
        tripReference: trip.reference,
        title: 'Booking confirmed',
        message:
            '${trip.from} to ${trip.to}  •  Seat ${trip.seat}  •  Rs ${trip.total}',
        time: _formatTime(trip.paidAt),
        icon: Icons.receipt_long_outlined,
        color: const Color(0xFF43A047),
        isTransaction: true,
      ),
  ];

  String _formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final period = date.hour < 12 ? 'AM' : 'PM';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}, '
        '$hour:${date.minute.toString().padLeft(2, '0')} $period';
  }

  void _toggleSelection(String id) {
    setState(() {
      if (!_selected.add(id)) {
        _selected.remove(id);
      }
    });
  }

  void _selectAll(List<_NotificationItem> notifications) {
    setState(() => _selected.addAll(notifications.map((item) => item.id)));
  }

  void _exitSelection() {
    setState(() {
      _selected.clear();
      _selecting = false;
    });
  }

  Future<void> _deleteSelected(List<_NotificationItem> notifications) async {
    if (_selected.isEmpty) return;

    final tripReferences = <String>{};
    final appIds = <String>{};
    for (final item in notifications) {
      if (!_selected.contains(item.id)) continue;
      if (item.tripReference != null) {
        tripReferences.add(item.tripReference!);
      } else {
        appIds.add(item.id);
      }
    }

    final userId = AppwriteAuthService.cachedUser?.id;
    if (tripReferences.isNotEmpty && userId != null) {
      try {
        await TripStore.delete(userId, tripReferences);
      } catch (_) {
        // The local trip list is refreshed below even when the backend fails.
      }
    }
    if (appIds.isNotEmpty) {
      _dismissed.addAll(appIds);
      await _saveDismissed();
    }

    if (!mounted) return;
    _exitSelection();
    await _loadTransactions();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr('{count} notifications deleted.', {
              'count': '${tripReferences.length + appIds.length}',
            }),
          ),
        ),
      );
  }

  Widget _notificationTile(_NotificationItem notification) {
    final isSelected = _selected.contains(notification.id);
    return RepaintBoundary(
      child: InkWell(
        onTap: _selecting ? () => _toggleSelection(notification.id) : null,
        onLongPress: () {
          setState(() {
            _selecting = true;
            _selected.add(notification.id);
          });
        },
        borderRadius: BorderRadius.circular(appCardRadius),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected
                ? accentColor(context).withValues(alpha: 0.08)
                : cardBackground(context),
            borderRadius: BorderRadius.circular(appCardRadius),
            border: Border.all(
              color: isSelected ? accentColor(context) : dividerColor(context),
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_selecting) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 10, top: 6),
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: isSelected,
                      onChanged: (_) => _toggleSelection(notification.id),
                      activeColor: accentColor(context),
                      side: BorderSide(color: dividerColor(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ),
              ],
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: notification.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  notification.icon,
                  color: notification.color,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: primaryText(context),
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (notification.isTransaction)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: notification.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Transaction',
                              style: TextStyle(
                                color: notification.color,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      notification.message,
                      style: TextStyle(
                        color: mutedText(context),
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      notification.time,
                      style: TextStyle(color: mutedText(context), fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _notificationList(List<_NotificationItem> notifications) {
    if (_trips == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (notifications.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 44,
                color: mutedText(context),
              ),
              const SizedBox(height: 12),
              Text(
                _selecting
                    ? 'No notifications to select.'
                    : 'No transaction notifications yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedText(context), fontSize: 15),
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        for (final notification in notifications)
          _notificationTile(notification),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final allNotifications = <_NotificationItem>[
      ..._transactionNotifications,
      ..._appNotifications,
    ];

    return Scaffold(
      backgroundColor: screenBackground(context),
      appBar: AppBar(
        backgroundColor: screenBackground(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: _selecting
            ? IconButton(
                icon: Icon(Icons.close_rounded, color: primaryText(context)),
                tooltip: tr('Cancel'),
                onPressed: _exitSelection,
              )
            : IconButton(
                icon: Icon(
                  directionalBackIcon(context),
                  textDirection: TextDirection.ltr,
                  color: primaryText(context),
                ),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
        title: Text(
          _selecting
              ? tr('{count} selected', {'count': '${_selected.length}'})
              : tr('Notifications'),
          style: TextStyle(
            color: primaryText(context),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_selecting)
            IconButton(
              icon: Icon(Icons.select_all_rounded, color: accentColor(context)),
              tooltip: tr('Select all'),
              onPressed: () => _selectAll(allNotifications),
            ),
          IconButton(
            icon: Icon(
              _selecting
                  ? Icons.delete_outline_rounded
                  : Icons.checklist_rounded,
              color: _selecting && _selected.isEmpty
                  ? mutedText(context)
                  : accentColor(context),
            ),
            tooltip: tr(_selecting ? 'Delete' : 'Select notifications'),
            onPressed: _selecting
                ? (_selected.isEmpty
                      ? null
                      : () => _deleteSelected(allNotifications))
                : () => setState(() => _selecting = true),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: accentColor(context),
          unselectedLabelColor: mutedText(context),
          indicatorColor: accentColor(context),
          indicatorWeight: 3,
          tabs: [
            Tab(
              icon: const Icon(Icons.notifications_none_rounded, size: 18),
              text: tr('All'),
            ),
            Tab(
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              text: tr('Transactions'),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _notificationList(allNotifications),
          _notificationList(_transactionNotifications),
        ],
      ),
    );
  }
}

class _NotificationItem {
  const _NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.icon,
    required this.color,
    required this.isTransaction,
    this.tripReference,
  });

  final String id;
  final String? tripReference;
  final String title;
  final String message;
  final String time;
  final IconData icon;
  final Color color;
  final bool isTransaction;
}
