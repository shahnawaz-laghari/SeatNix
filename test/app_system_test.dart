import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:seatnix/screens/bus_seat_screen.dart';
import 'package:seatnix/screens/main_shell.dart';
import 'package:seatnix/screens/payment_screen.dart';
import 'package:seatnix/screens/signin_screen.dart';
import 'package:seatnix/screens/success_screen.dart';
import 'package:seatnix/screens/ticket_screen.dart';
import 'package:seatnix/services/active_journey.dart';
import 'package:seatnix/services/appwrite_backend.dart';
import 'package:seatnix/services/auth_service.dart';
import 'package:seatnix/services/role_store.dart';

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

Future<void> _pick(WidgetTester tester, String hint, String city) async {
  await tester.tap(find.text(hint));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), city);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, city));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppwriteBackend.remoteDisabled = true;
    activeJourney.value = null;
    roleController.value = AccountRole.passenger;
    AppwriteAuthService.cachedUser = const SeatNixUser(
      id: 'u1',
      name: 'Derwesh',
      email: 'user@example.com',
      phoneNumber: '+923001234567',
      emailVerified: true,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
  });

  testWidgets('full passenger booking journey', (tester) async {
    await tester.binding.setSurfaceSize(const Size(488, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(home: SignInScreen(authService: _FakeAuthService())),
    );
    await tester.pumpAndSettle();

    final authFields = find.byType(TextFormField);
    await tester.enterText(authFields.at(0), 'user@example.com');
    await tester.enterText(authFields.at(1), 'password123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);

    await _pick(tester, 'Boarding from', 'FET');
    await _pick(tester, 'To destination', 'Phatak');
    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find Buses'));
    await tester.pumpAndSettle();
    expect(find.byType(BusSeatScreen), findsOneWidget);

    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentScreen), findsOneWidget);

    await tester.tap(find.text('Pay Now'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.text('Please enter a valid wallet number'), findsNothing);
    expect(find.byType(SuccessScreen), findsOneWidget);

    await tester.tap(find.text('Check Ticket'));
    await tester.pumpAndSettle();
    expect(find.byType(TicketScreen), findsOneWidget);
    expect(find.text('e-Ticket'), findsOneWidget);
  });
}
