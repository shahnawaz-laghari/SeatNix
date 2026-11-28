import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/bus_assignment.dart';
import '../screens/about_sheet.dart';
import '../screens/bus_seat_screen.dart';
import '../screens/change_password_screen.dart';
import '../screens/customer_service_screen.dart';
import '../screens/edit_profile_screen.dart';
import '../screens/email_verification_code_screen.dart';
import '../screens/email_verification_link_screen.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/legal_screens.dart';
import '../screens/main_shell.dart';
import '../screens/map_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/otp_verification_screen.dart';
import '../screens/payment_details_screen.dart';
import '../screens/payment_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/set_new_password_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/signin_screen.dart';
import '../screens/signup_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/success_screen.dart';
import '../screens/ticket_screen.dart';
import '../screens/travel_history_screen.dart';

/// Debug-only helper used to capture screenshots of every screen with Chrome.
Widget? screenshotScreen(String key, AuthService auth) {
  AppwriteAuthService.cachedUser = const SeatNixUser(
    id: 'screenshot-user',
    name: 'Derwesh',
    email: 'send2derwesh@gmail.com',
    phoneNumber: '+923001234567',
    emailVerified: true,
  );
  AppwriteAuthService.cachedAvatar = null;
  final date = DateTime(2026, 11, 25, 10);

  switch (key) {
    case 'splash':
      return SplashScreen(authService: auth);
    case 'signin':
      return SignInScreen(authService: auth);
    case 'signup':
      return SignUpScreen(authService: auth);
    case 'forgot':
      return ForgotPasswordScreen(authService: auth);
    case 'otp':
      return OtpVerificationScreen(
        authService: auth,
        email: AppwriteAuthService.cachedUser!.email,
      );
    case 'email_code':
      return EmailVerificationCodeScreen(
        authService: auth,
        userId: AppwriteAuthService.cachedUser!.id,
      );
    case 'email_link':
      return EmailVerificationLinkScreen(
        authService: auth,
        userId: AppwriteAuthService.cachedUser!.id,
        secret: 'preview',
      );
    case 'set_password':
      return SetNewPasswordScreen(authService: auth);
    case 'home':
      return MainShell(authService: auth);
    case 'shell':
      return MainShell(authService: auth);
    case 'map':
      return MapScreen(authService: auth);
    case 'bus_seat':
      return BusSeatScreen(from: 'FET', to: 'Phatak', travelDate: date);
    case 'payment':
      return PaymentScreen(
        from: 'FET',
        to: 'Phatak',
        seats: const ['1', '2'],
        travelDate: date,
        bus: sampleBusAssignment,
      );
    case 'payment_details':
      return const PaymentDetailsScreen();
    case 'success':
      return SuccessScreen(
        bookingId: 'AB12CD34',
        from: 'FET',
        to: 'Phatak',
        seat: '1, 2',
        travelDate: date,
        paymentMethod: 'EasyPaisa',
        bus: sampleBusAssignment,
      );
    case 'ticket':
      return TicketScreen(
        bookingId: 'AB12CD34',
        from: 'FET',
        to: 'Phatak',
        seat: '1, 2',
        travelDate: date,
        paymentMethod: 'EasyPaisa',
        bus: sampleBusAssignment,
      );
    case 'travel_history':
      return const TravelHistoryScreen();
    case 'notifications':
      return const NotificationsScreen();
    case 'profile':
      return ProfileScreen(authService: auth);
    case 'edit_profile':
      return EditProfileScreen(authService: auth);
    case 'change_password':
      return ChangePasswordScreen(authService: auth);
    case 'settings':
      return SettingsScreen(authService: auth);
    case 'customer_service':
      return const CustomerServiceScreen();
    case 'about':
      return const AboutSheet(version: '1.0.0');
    case 'privacy':
      return const LegalDocumentScreen(
        titleKey: 'Privacy policy',
        sections: privacyPolicySections,
      );
    case 'terms':
      return const LegalDocumentScreen(
        titleKey: 'Terms of service',
        sections: termsSections,
      );
    default:
      return null;
  }
}
