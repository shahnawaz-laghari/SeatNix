import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:seatnix/services/auth_service.dart';
import 'package:seatnix/services/bus_assignment.dart';
import 'package:seatnix/screens/about_sheet.dart';
import 'package:seatnix/screens/bus_seat_screen.dart';
import 'package:seatnix/screens/change_password_screen.dart';
import 'package:seatnix/screens/customer_service_screen.dart';
import 'package:seatnix/screens/edit_profile_screen.dart';
import 'package:seatnix/screens/email_verification_code_screen.dart';
import 'package:seatnix/screens/email_verification_link_screen.dart';
import 'package:seatnix/screens/forgot_password_screen.dart';
import 'package:seatnix/screens/home_screen.dart';
import 'package:seatnix/screens/legal_screens.dart';
import 'package:seatnix/screens/notifications_screen.dart';
import 'package:seatnix/screens/otp_verification_screen.dart';
import 'package:seatnix/screens/payment_details_screen.dart';
import 'package:seatnix/screens/payment_screen.dart';
import 'package:seatnix/screens/profile_screen.dart';
import 'package:seatnix/screens/set_new_password_screen.dart';
import 'package:seatnix/screens/settings_screen.dart';
import 'package:seatnix/screens/signin_screen.dart';
import 'package:seatnix/screens/signup_screen.dart';
import 'package:seatnix/screens/splash_screen.dart';
import 'package:seatnix/screens/success_screen.dart';
import 'package:seatnix/screens/ticket_screen.dart';
import 'package:seatnix/screens/travel_history_screen.dart';

const _user = SeatNixUser(
  id: 'screenshot-user',
  name: 'Derwesh',
  email: 'send2derwesh@gmail.com',
  phoneNumber: '+923001234567',
  emailVerified: true,
);

final _date = DateTime(2026, 11, 25, 10);

class FakeAuthService implements AuthService {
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
  Future<bool> hasSession() async => true;

  @override
  Future<SeatNixUser?> currentUser() async => _user;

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
  final auth = FakeAuthService();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (call) async => <String, Object?>{
        'appName': 'SeatNix',
        'packageName': 'com.seatnix.app',
        'version': '1.0.0',
        'buildNumber': '1',
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => Directory.systemTemp.path,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (call) async => null,
    );
    messenger.setMockStreamHandler(
      const EventChannel('xyz.luan/audioplayers.global/events'),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    AppwriteAuthService.cachedUser = _user;
    AppwriteAuthService.cachedAvatar = null;
  });

  Future<void> capture(WidgetTester tester, String name, Widget screen) async {
    await tester.binding.setSurfaceSize(const Size(488, 975));
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: screen));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/$name.png'),
    );
    // Let any late platform/network timers finish before the test ends.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
  }

  testWidgets('01 splash', (tester) async {
    await capture(tester, '01_splash', SplashScreen(authService: auth));
  });

  testWidgets('02 sign in', (tester) async {
    await capture(tester, '02_sign_in', SignInScreen(authService: auth));
  });

  testWidgets('03 sign up', (tester) async {
    await capture(tester, '03_sign_up', SignUpScreen(authService: auth));
  });

  testWidgets('04 forgot password', (tester) async {
    await capture(
      tester,
      '04_forgot_password',
      ForgotPasswordScreen(authService: auth),
    );
  });

  testWidgets('05 otp verification', (tester) async {
    await capture(
      tester,
      '05_otp_verification',
      OtpVerificationScreen(authService: auth, email: _user.email),
    );
  });

  testWidgets('06 email verification code', (tester) async {
    await capture(
      tester,
      '06_email_verification_code',
      EmailVerificationCodeScreen(authService: auth, userId: _user.id),
    );
  });

  testWidgets('07 email verification link', (tester) async {
    await capture(
      tester,
      '07_email_verification_link',
      EmailVerificationLinkScreen(
        authService: auth,
        userId: _user.id,
        secret: 'test-secret',
      ),
    );
  });

  testWidgets('08 set new password', (tester) async {
    await capture(
      tester,
      '08_set_new_password',
      SetNewPasswordScreen(authService: auth),
    );
  });

  testWidgets('09 home', (tester) async {
    await capture(tester, '09_home', HomeScreen(authService: auth));
  });

  testWidgets('10 bus seat', (tester) async {
    await capture(
      tester,
      '10_bus_seat',
      BusSeatScreen(from: 'FET', to: 'Phatak', travelDate: _date),
    );
  });

  testWidgets('11 payment', (tester) async {
    await capture(
      tester,
      '11_payment',
      PaymentScreen(
        from: 'FET',
        to: 'Phatak',
        seats: const ['1', '2'],
        travelDate: _date,
        bus: sampleBusAssignment,
      ),
    );
  });

  testWidgets('12 payment details', (tester) async {
    AppwriteAuthService.cachedUser = null;
    await capture(tester, '12_payment_details', const PaymentDetailsScreen());
  });

  testWidgets('13 success', (tester) async {
    await capture(
      tester,
      '13_success',
      SuccessScreen(
        bookingId: 'AB12CD34',
        from: 'FET',
        to: 'Phatak',
        seat: '1, 2',
        travelDate: _date,
        paymentMethod: 'EasyPaisa',
        bus: sampleBusAssignment,
      ),
    );
  });

  testWidgets('14 ticket', (tester) async {
    await capture(
      tester,
      '14_ticket',
      TicketScreen(
        bookingId: 'AB12CD34',
        from: 'FET',
        to: 'Phatak',
        seat: '1, 2',
        travelDate: _date,
        paymentMethod: 'EasyPaisa',
        bus: sampleBusAssignment,
      ),
    );
  });

  testWidgets('15 travel history', (tester) async {
    AppwriteAuthService.cachedUser = null;
    await capture(tester, '15_travel_history', const TravelHistoryScreen());
  });

  testWidgets('16 notifications', (tester) async {
    AppwriteAuthService.cachedUser = null;
    await capture(tester, '16_notifications', const NotificationsScreen());
  });

  testWidgets('17 profile', (tester) async {
    await capture(tester, '17_profile', ProfileScreen(authService: auth));
  });

  testWidgets('18 edit profile', (tester) async {
    await capture(
      tester,
      '18_edit_profile',
      EditProfileScreen(authService: auth),
    );
  });

  testWidgets('19 change password', (tester) async {
    await capture(
      tester,
      '19_change_password',
      ChangePasswordScreen(authService: auth),
    );
  });

  testWidgets('20 settings', (tester) async {
    await capture(tester, '20_settings', SettingsScreen(authService: auth));
  });

  testWidgets('21 customer service', (tester) async {
    await capture(tester, '21_customer_service', const CustomerServiceScreen());
  });

  testWidgets('22 about', (tester) async {
    await capture(tester, '22_about', const AboutSheet(version: '1.0.0'));
  });

  testWidgets('23 privacy policy', (tester) async {
    await capture(
      tester,
      '23_privacy_policy',
      const LegalDocumentScreen(
        titleKey: 'Privacy policy',
        sections: privacyPolicySections,
      ),
    );
  });

  testWidgets('24 terms of service', (tester) async {
    await capture(
      tester,
      '24_terms_of_service',
      const LegalDocumentScreen(
        titleKey: 'Terms of service',
        sections: termsSections,
      ),
    );
  });
}
