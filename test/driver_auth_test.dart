import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:seatnix/screens/driver_screen.dart';
import 'package:seatnix/screens/main_shell.dart';
import 'package:seatnix/screens/signin_screen.dart';
import 'package:seatnix/screens/signup_screen.dart';
import 'package:seatnix/services/auth_service.dart';
import 'package:seatnix/services/role_store.dart';

class _FakeAuthService implements AuthService {
  AccountRole? lastRole;
  String? lastLicense;
  String? lastPlate;
  String? lastBusModel;

  @override
  Future<void> signIn({required String email, required String password}) async {
    // Simulate the backend returning the account's stored driver role.
    await roleController.save(
      AccountRole.driver,
      licenseNumber: 'DL-123',
      plateNumber: 'GK-1234',
      busModel: 'Volvo 9700',
    );
  }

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
  }) async {
    lastRole = role;
    lastLicense = licenseNumber;
    lastPlate = plateNumber;
    lastBusModel = busModel;
    return const SignUpResult(requiresCode: false);
  }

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
  }) async {}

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
  }) async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    roleController.value = AccountRole.passenger;
  });

  testWidgets('role switch changes sign-in copy and registration fields', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: SignInScreen(authService: _FakeAuthService())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back!'), findsOneWidget);
    await tester.tap(find.text('Driver'));
    await tester.pumpAndSettle();
    expect(find.text('Driver sign in'), findsOneWidget);

    await tester.tap(find.text('create an account'));
    await tester.pumpAndSettle();

    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.text('Driver registration'), findsOneWidget);
    expect(find.text('License no'), findsOneWidget);
    expect(find.text('Number plate'), findsOneWidget);
    expect(find.text('Bus model'), findsOneWidget);
  });

  testWidgets('driver sign-in opens the driver dashboard', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SignInScreen(
          authService: _FakeAuthService(),
          role: AccountRole.driver,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'driver@example.com');
    await tester.enterText(fields.at(1), 'password123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.byType(DriverScreen), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
  });

  testWidgets('driver registration sends bus details to the backend', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(488, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = _FakeAuthService();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      SignUpScreen(authService: auth, role: AccountRole.driver),
                ),
              ),
              child: const Text('Register'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'driver1');
    await tester.enterText(fields.at(1), 'driver@example.com');
    await tester.enterText(fields.at(2), '+923001234567');
    await tester.enterText(fields.at(3), 'DL-123');
    await tester.enterText(fields.at(4), 'GK-4567');
    await tester.enterText(fields.at(5), 'Volvo 9700');
    await tester.enterText(fields.at(6), 'password123');
    await tester.enterText(fields.at(7), 'password123');
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(auth.lastRole, AccountRole.driver);
    expect(auth.lastLicense, 'DL-123');
    expect(auth.lastPlate, 'GK-4567');
    expect(auth.lastBusModel, 'Volvo 9700');
  });

  testWidgets('username with spaces is accepted', (tester) async {
    await tester.binding.setSurfaceSize(const Size(488, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = _FakeAuthService();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SignUpScreen(authService: auth),
                ),
              ),
              child: const Text('Register'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Shahnawaz Ahmed');
    await tester.enterText(fields.at(1), 'user@example.com');
    await tester.enterText(fields.at(2), '+923001234567');
    await tester.enterText(fields.at(3), 'password123');
    await tester.enterText(fields.at(4), 'password123');
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(auth.lastRole, AccountRole.passenger);
  });
}
