import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:seatnix/screens/driver_edit_profile_screen.dart';
import 'package:seatnix/screens/map_screen.dart';
import 'package:seatnix/services/auth_service.dart';
import 'package:seatnix/services/role_store.dart';

class _FakeAuthService implements AuthService {
  String? lastName;
  String? lastPlate;
  String? lastLicense;
  String? lastBusModel;

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}

  @override
  Future<SignUpResult> signUp({
    required String username,
    required String phoneNumber,
    required String email,
    required String password,
    AccountRole role = AccountRole.passenger,
    String? licenseNumber,
    String? plateNumber,
    String? busModel,
  }) async => const SignUpResult(requiresCode: false);

  @override
  Future<void> logout() async {}

  @override
  Future<void> verifyEmailLink({
    required String userId,
    required String secret,
  }) async {}

  @override
  Future<void> verifyEmailCode({
    required String userId,
    required String code,
  }) async {}

  @override
  Future<bool> hasSession() async => false;

  @override
  Future<SeatNixUser?> currentUser() async => null;

  @override
  Future<Uint8List?> currentAvatar() async => null;

  @override
  Future<void> updateProfile({
    required String username,
    required String phoneNumber,
  }) async {
    lastName = username;
  }

  @override
  Future<String> updateAvatar({
    required Uint8List bytes,
    required String contentType,
  }) async => '';

  @override
  Future<void> sendPasswordReset({required String email}) async {}

  @override
  Future<void> verifyRecoveryCode({
    required String email,
    required String code,
  }) async {}

  @override
  Future<void> updatePassword({required String password}) async {}

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {}

  @override
  Future<void> saveAccountRole(AccountRole role) async {}

  @override
  Future<void> saveDriverProfile({
    required String licenseNumber,
    required String plateNumber,
    required String busModel,
  }) async {
    lastLicense = licenseNumber;
    lastPlate = plateNumber;
    lastBusModel = busModel;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppwriteAuthService.cachedUser = const SeatNixUser(
      id: 'u1',
      name: 'Old Name',
      email: 'driver@example.com',
      phoneNumber: '+923001234567',
      emailVerified: true,
    );
  });

  testWidgets('driver can edit profile with spaces in the name', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(488, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await roleController.save(
      AccountRole.driver,
      licenseNumber: 'DL-1',
      plateNumber: 'GK-1111',
      busModel: 'Volvo 9700',
    );
    final auth = _FakeAuthService();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DriverEditProfileScreen(authService: auth),
                ),
              ),
              child: const Text('Edit'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Shahnawaz Ahmed');
    await tester.enterText(fields.at(2), 'DL-98765');
    await tester.enterText(fields.at(3), 'GK-9999');
    await tester.enterText(fields.at(4), 'Higer KLQ6119');
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(auth.lastName, 'Shahnawaz Ahmed');
    expect(auth.lastLicense, 'DL-98765');
    expect(auth.lastPlate, 'GK-9999');
    expect(auth.lastBusModel, 'Higer KLQ6119');
    expect(roleController.plateNumber, 'GK-9999');
    expect(AppwriteAuthService.cachedUser?.name, 'Shahnawaz Ahmed');
  });

  testWidgets('driver live route shows the registered driver and bus', (
    tester,
  ) async {
    await roleController.save(
      AccountRole.driver,
      licenseNumber: 'DL-1',
      plateNumber: 'GK-1234',
      busModel: 'Volvo 9700',
    );
    AppwriteAuthService.cachedUser = const SeatNixUser(
      id: 'u1',
      name: 'Shahnawaz Ahmed',
      email: 'driver@example.com',
      phoneNumber: '+923001234567',
      emailVerified: true,
    );

    await tester.pumpWidget(
      MaterialApp(home: MapScreen(authService: _FakeAuthService())),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Shahnawaz Ahmed'), findsOneWidget);
    expect(find.text('GK-1234'), findsOneWidget);
    expect(find.text('Volvo 9700'), findsOneWidget);
  });
}
