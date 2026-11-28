import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/account_role.dart';

/// Which account type is signed in / being registered.
class RoleController extends ValueNotifier<AccountRole> {
  RoleController() : super(AccountRole.passenger);

  static const _roleKey = 'account_role';
  static const _licenseKey = 'driver_license';
  static const _plateKey = 'driver_plate';
  static const _modelKey = 'driver_bus_model';

  String? licenseNumber;
  String? plateNumber;
  String? busModel;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    value = switch (prefs.getString(_roleKey)) {
      'driver' => AccountRole.driver,
      _ => AccountRole.passenger,
    };
    licenseNumber = prefs.getString(_licenseKey);
    plateNumber = prefs.getString(_plateKey);
    busModel = prefs.getString(_modelKey);
  }

  Future<void> save(
    AccountRole role, {
    String? licenseNumber,
    String? plateNumber,
    String? busModel,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final isDriver = role == AccountRole.driver;
    final savedLicense = isDriver
        ? (licenseNumber ?? this.licenseNumber ?? '')
        : '';
    final savedPlate = isDriver ? (plateNumber ?? this.plateNumber ?? '') : '';
    final savedModel = isDriver ? (busModel ?? this.busModel ?? '') : '';
    await prefs.setString(_roleKey, role.name);
    await prefs.setString(_licenseKey, savedLicense);
    await prefs.setString(_plateKey, savedPlate);
    await prefs.setString(_modelKey, savedModel);
    this.licenseNumber = savedLicense.isEmpty ? null : savedLicense;
    this.plateNumber = savedPlate.isEmpty ? null : savedPlate;
    this.busModel = savedModel.isEmpty ? null : savedModel;
    value = role;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_roleKey);
    await prefs.remove(_licenseKey);
    await prefs.remove(_plateKey);
    await prefs.remove(_modelKey);
    licenseNumber = null;
    plateNumber = null;
    busModel = null;
    value = AccountRole.passenger;
  }
}

final roleController = RoleController();
