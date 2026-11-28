import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/appwrite_config.dart';
import '../models/trip.dart';
import 'appwrite_backend.dart';

class TripStore {
  static String _key(String userId) => 'trips_$userId';
  static String _lastPaymentKey(String userId) => 'last_payment_$userId';

  static Future<List<Trip>> load(String userId) async {
    final localTrips = await _loadLocal(userId);
    if (!AppwriteBackend.tripsConfigured) return localTrips;

    final List<Trip> remoteTrips;
    try {
      final rows = await AppwriteBackend.tables.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.tripsTableId,
        queries: [Query.equal('userId', userId), Query.orderDesc('paidAt')],
      );
      remoteTrips = rows.rows.map((row) => Trip.fromJson(row.data)).toList();
    } on AppwriteException {
      return localTrips;
    }
    final localByReference = {
      for (final trip in localTrips) trip.reference: trip,
    };
    final byReference = <String, Trip>{
      for (final trip in localTrips) trip.reference: trip,
      for (final trip in remoteTrips)
        trip.reference: _mergeBusDetails(
          trip,
          localByReference[trip.reference],
        ),
    };
    final trips = byReference.values.toList()
      ..sort((a, b) {
        final byDate = b.paidAt.compareTo(a.paidAt);
        return byDate != 0 ? byDate : b.reference.compareTo(a.reference);
      });
    return trips;
  }

  /// Bus details are stored only on this device, so keep them when a remote
  /// copy of the same trip arrives without them.
  static Trip _mergeBusDetails(Trip remote, Trip? local) {
    if (local == null || remote.busModel != null || local.busModel == null) {
      return remote;
    }
    return Trip(
      reference: remote.reference,
      from: remote.from,
      to: remote.to,
      seat: remote.seat,
      travelDate: remote.travelDate,
      total: remote.total,
      paymentMethod: remote.paymentMethod,
      paymentDetail: remote.paymentDetail,
      paidAt: remote.paidAt,
      busModel: local.busModel,
      busPlate: local.busPlate,
      busDriver: local.busDriver,
    );
  }

  static Future<void> add(String userId, Trip trip) async {
    await _addLocal(userId, trip);
    await _saveLastPaymentLocal(userId, trip);
    if (!AppwriteBackend.tripsConfigured) return;

    await AppwriteBackend.tables.createRow(
      databaseId: AppwriteConfig.databaseId,
      tableId: AppwriteConfig.tripsTableId,
      // Deterministic id means a retried payment updates the same row.
      rowId: trip.reference,
      data: {...trip.toRemoteJson(), 'userId': userId},
      permissions: [
        Permission.read(Role.user(userId)),
        Permission.update(Role.user(userId)),
        Permission.delete(Role.user(userId)),
      ],
    );
    await _saveLastPaymentRemote(userId, trip);
  }

  static Future<Trip?> loadLastPayment(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final localJson = prefs.getString(_lastPaymentKey(userId));
    Trip? localLastPayment;
    if (localJson != null) {
      try {
        localLastPayment = Trip.fromJson(
          jsonDecode(localJson) as Map<String, dynamic>,
        );
      } on FormatException {
        await prefs.remove(_lastPaymentKey(userId));
      } on TypeError {
        await prefs.remove(_lastPaymentKey(userId));
      }
    }

    Trip? remoteLastPayment;
    try {
      if (AppwriteBackend.tripsConfigured) {
        final user = await AppwriteBackend.account.get();
        if (user.$id == userId) {
          remoteLastPayment = _tripFromMap(user.prefs.data['lastPayment']);
        }
      }
    } catch (_) {
      // Fall back to this device's copy when offline, signed out or the
      // backend is unreachable.
    }

    if (localLastPayment != null || remoteLastPayment != null) {
      final saved =
          [localLastPayment, remoteLastPayment].whereType<Trip>().toList()
            ..sort((a, b) => b.paidAt.compareTo(a.paidAt));
      final last = saved.first;
      if (localLastPayment?.reference != last.reference) {
        await _saveLastPaymentLocal(userId, last);
      }
      if (remoteLastPayment?.reference != last.reference) {
        try {
          await _saveLastPaymentRemote(userId, last);
        } on AppwriteException {
          // Local last-payment cache remains available if offline.
        }
      }
      return last;
    }

    // Migrate the last payment from older app versions, where it existed only
    // as a trip-history row.
    final trips = await load(userId);
    if (trips.isEmpty) return null;
    final last = trips.first;
    await _saveLastPaymentLocal(userId, last);
    try {
      await _saveLastPaymentRemote(userId, last);
    } on AppwriteException {
      // Local history remains the fallback if updating preferences fails.
    }
    return last;
  }

  static Future<void> delete(String userId, Set<String> references) async {
    if (references.isEmpty) return;

    if (AppwriteBackend.tripsConfigured) {
      final rows = await AppwriteBackend.tables.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.tripsTableId,
        queries: [
          Query.equal('userId', userId),
          Query.equal('reference', references.toList()),
        ],
      );

      final rowsToDelete = rows.rows;
      for (final row in rowsToDelete) {
        await AppwriteBackend.tables.deleteRow(
          databaseId: AppwriteConfig.databaseId,
          tableId: AppwriteConfig.tripsTableId,
          rowId: row.$id,
        );
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final remaining = (prefs.getStringList(_key(userId)) ?? const <String>[])
        .where((item) {
          final trip = Trip.fromJson(jsonDecode(item) as Map<String, dynamic>);
          return !references.contains(trip.reference);
        })
        .toList();
    await prefs.setStringList(_key(userId), remaining);
  }

  static Future<List<Trip>> _loadLocal(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key(userId)) ?? const <String>[];
    return raw
        .map((item) => Trip.fromJson(jsonDecode(item) as Map<String, dynamic>))
        .toList();
  }

  static Future<void> _addLocal(String userId, Trip trip) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = List<String>.from(
      prefs.getStringList(_key(userId)) ?? const <String>[],
    );
    raw.insert(0, jsonEncode(trip.toJson()));
    await prefs.setStringList(_key(userId), raw);
  }

  static Future<void> _saveLastPaymentLocal(String userId, Trip trip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastPaymentKey(userId), jsonEncode(trip.toJson()));
  }

  static Future<void> _saveLastPaymentRemote(String userId, Trip trip) async {
    if (!AppwriteBackend.tripsConfigured) return;
    final user = await AppwriteBackend.account.get();
    if (user.$id != userId) return;
    await AppwriteBackend.account.updatePrefs(
      prefs: {...user.prefs.data, 'lastPayment': trip.toRemoteJson()},
    );
  }

  static Trip? _tripFromMap(Object? value) {
    if (value is! Map) return null;
    try {
      return Trip.fromJson(Map<String, dynamic>.from(value));
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
