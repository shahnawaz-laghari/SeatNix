import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:seatnix/screens/home_screen.dart';
import 'package:seatnix/services/active_journey.dart';
import 'package:seatnix/screens/main_shell.dart';
import 'package:seatnix/screens/map_screen.dart';
import 'package:seatnix/screens/settings_screen.dart';
import 'package:seatnix/services/auth_service.dart';

class _FakeAuthService implements AuthService {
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
    activeJourney.value = null;
  });

  testWidgets('bottom navigation switches Home, Map and Settings', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: MainShell(authService: _FakeAuthService())),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(find.text('Map'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.textContaining('FET'), findsWidgets);

    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  Future<void> pick(WidgetTester tester, String hint, String city) async {
    await tester.tap(find.text(hint));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), city);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, city));
    await tester.pumpAndSettle();
  }

  testWidgets('map shows the route selected on the home screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: MainShell(authService: _FakeAuthService())),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await pick(tester, 'Boarding from', 'Hyderabad');
    await pick(tester, 'To destination', 'Jamshoro');

    await tester.tap(find.text('Map'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('Hyderabad'), findsWidgets);
    expect(find.textContaining('Jamshoro'), findsWidgets);
  });
}
