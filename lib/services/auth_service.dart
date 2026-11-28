import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'package:flutter/foundation.dart';

import '../config/appwrite_config.dart';
import '../models/account_role.dart';
import 'appwrite_backend.dart';
import 'role_store.dart';

export '../models/account_role.dart' show AccountRole;

class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => message;
}

class EmailVerificationRequiredException extends AuthException {
  const EmailVerificationRequiredException(this.userId)
    : super(
        'Your email is not verified yet. Enter the code we just emailed you.',
      );

  final String userId;
}

class SignUpResult {
  const SignUpResult({required this.requiresCode, this.userId});

  final bool requiresCode;
  final String? userId;
}

/// Which screen produced the error, so the message can name the right action.
enum AuthFlow { signIn, signUp, generic }

/// Converts raw Appwrite errors into messages that say exactly what the user
/// did wrong and what to do next.
String friendlyAuthMessage(
  AppwriteException error, {
  AuthFlow flow = AuthFlow.generic,
}) {
  final type = (error.type ?? '').toLowerCase();
  final message = (error.message ?? '').toLowerCase();

  if (type.contains('network') ||
      message.contains('failed host lookup') ||
      message.contains('connection') ||
      message.contains('timed out')) {
    return 'No internet connection. Check your connection and try again.';
  }
  if (type.contains('rate_limit') ||
      error.code == 429 ||
      message.contains('rate limit') ||
      message.contains('too many requests')) {
    return 'Too many attempts. Wait a few minutes before trying again.';
  }
  if (type.contains('user_disabled') ||
      type.contains('blocked') ||
      message.contains('disabled')) {
    return 'This account has been disabled. Please contact support.';
  }
  if (type.contains('invalid_credentials') ||
      message.contains('invalid credentials')) {
    return 'The password you entered is incorrect. Try again or reset it.';
  }
  if (type.contains('user_not_found') || message.contains('user not found')) {
    return flow == AuthFlow.signUp
        ? 'No account was found for this email. Try a different email.'
        : 'No account exists for this email. Create one first.';
  }
  if (type.contains('already_exists') || type.contains('duplicate')) {
    if (message.contains('phone')) {
      return 'This phone number is already registered. Use another number.';
    }
    if (message.contains('user id') || message.contains('username')) {
      return 'That username is already taken. Choose another one.';
    }
    return 'An account with this email already exists. Sign in instead.';
  }
  if ((type.contains('email') && type.contains('invalid')) ||
      message.contains('invalid email')) {
    return 'Enter a valid email address, like name@example.com.';
  }
  if (type.contains('email_not_verified') || message.contains('not verified')) {
    return 'Verify your email before signing in.';
  }
  if (type.contains('otp') ||
      type.contains('token') ||
      message.contains('invalid code') ||
      message.contains('expired')) {
    return 'That code is invalid or has expired. Request a new one.';
  }
  if (type.contains('password') || message.contains('password')) {
    if (message.contains('short') ||
        message.contains('length') ||
        message.contains('at least')) {
      return 'Your password must be at least 8 characters long.';
    }
    if (message.contains('digit') || message.contains('number')) {
      return 'Your password must include at least one number.';
    }
    if (message.contains('uppercase') || message.contains('capital')) {
      return 'Your password must include an uppercase letter.';
    }
    if (message.contains('special') || message.contains('symbol')) {
      return 'Your password must include a special character.';
    }
    return 'Your password does not meet the requirements. Use at least 8 '
        'characters with letters and numbers.';
  }
  if (error.code == 401) {
    return 'Your session has expired. Please sign in again.';
  }
  return error.message ?? 'Something went wrong. Please try again.';
}

class SeatNixUser {
  const SeatNixUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phoneNumber,
    required this.emailVerified,
  });

  final String id;
  final String name;
  final String email;
  final String phoneNumber;
  final bool emailVerified;
}

abstract class AuthService {
  Future<void> signIn({required String email, required String password});

  Future<SignUpResult> signUp({
    required String username,
    required String phoneNumber,
    required String email,
    required String password,
    AccountRole role = AccountRole.passenger,
    String? licenseNumber,
    String? plateNumber,
    String? busModel,
  });

  Future<void> logout();

  Future<void> verifyEmailLink({
    required String userId,
    required String secret,
  });

  Future<void> verifyEmailCode({required String userId, required String code});

  Future<bool> hasSession();

  Future<SeatNixUser?> currentUser();

  Future<Uint8List?> currentAvatar();

  Future<void> updateProfile({
    required String username,
    required String phoneNumber,
  });

  Future<String> updateAvatar({
    required Uint8List bytes,
    required String contentType,
  });

  Future<void> sendPasswordReset({required String email});

  Future<void> verifyRecoveryCode({
    required String email,
    required String code,
  });

  Future<void> updatePassword({required String password});

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  });

  /// Default no-ops keep simple test doubles valid; the real backend stores
  /// the role and driver details in account preferences.
  Future<void> saveAccountRole(AccountRole role) async {}

  Future<void> saveDriverProfile({
    required String licenseNumber,
    required String plateNumber,
    required String busModel,
  }) async {}
}

class AppwriteAuthService implements AuthService {
  static SeatNixUser? cachedUser;
  static Uint8List? cachedAvatar;
  static String? _cachedAvatarUserId;

  String? _recoveryUserId;
  String? _recoveryEmail;
  String? _recoveryCode;

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await AppwriteBackend.account.createEmailPasswordSession(
        email: email.trim(),
        password: password,
      );
      final user = await AppwriteBackend.account.get();
      if (!user.emailVerification) {
        String? verificationUserId;
        try {
          if (kIsWeb) {
            await _sendVerificationLink();
          } else {
            verificationUserId =
                (await AppwriteBackend.account.createEmailVerificationOTP())
                    .userId;
          }
        } finally {
          try {
            await AppwriteBackend.account.deleteSession(sessionId: 'current');
          } on AppwriteException {
            // The user will still be blocked from app screens until verified.
          }
          cachedUser = null;
        }
        if (verificationUserId != null) {
          throw EmailVerificationRequiredException(verificationUserId);
        }
        throw const AuthException(
          'Please verify your email. We sent you a new verification link.',
        );
      }
      cachedAvatar = null;
      _cachedAvatarUserId = null;
      await _syncRoleFromPrefs(user);
      _cacheUser(user);
    } on AppwriteException catch (e) {
      throw AuthException(friendlyAuthMessage(e, flow: AuthFlow.signIn));
    }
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
    try {
      final user = await AppwriteBackend.account.create(
        userId: ID.unique(),
        email: email.trim(),
        password: password,
        name: username.trim(),
      );
      await AppwriteBackend.account.createEmailPasswordSession(
        email: email.trim(),
        password: password,
      );
      try {
        // Write everything while the sign-up session is still active: it is
        // deleted in the finally block below for email verification.
        await AppwriteBackend.account.updatePrefs(
          prefs: {
            ...user.prefs.data,
            'phone_number': phoneNumber.trim(),
            'accountRole': role.name,
            if (role == AccountRole.driver) ...{
              'isDriver': true,
              'driverLicense': licenseNumber?.trim() ?? '',
              'driverPlate': plateNumber?.trim() ?? '',
              'driverBusModel': busModel?.trim() ?? '',
            },
          },
        );
        if (kIsWeb) {
          await _sendVerificationLink();
          return const SignUpResult(requiresCode: false);
        }
        final token = await AppwriteBackend.account
            .createEmailVerificationOTP();
        return SignUpResult(requiresCode: true, userId: token.userId);
      } finally {
        try {
          await AppwriteBackend.account.deleteSession(sessionId: 'current');
        } on AppwriteException {
          // Ignore cleanup failure; email verification still gates the account.
        }
        cachedUser = null;
        cachedAvatar = null;
        _cachedAvatarUserId = null;
      }
    } on AppwriteException catch (e) {
      throw AuthException(friendlyAuthMessage(e, flow: AuthFlow.signUp));
    }
  }

  String get _verificationRedirectUrl {
    final uri = Uri.base;
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: '/',
    ).toString();
  }

  Future<void> _sendVerificationLink() async {
    await AppwriteBackend.account.createEmailVerification(
      url: _verificationRedirectUrl,
    );
  }

  @override
  Future<void> logout() async {
    try {
      await AppwriteBackend.account.deleteSession(sessionId: 'current');
      cachedUser = null;
      cachedAvatar = null;
      _cachedAvatarUserId = null;
    } on AppwriteException catch (e) {
      throw AuthException(e.message ?? 'Could not sign out.');
    }
  }

  @override
  Future<bool> hasSession() async {
    try {
      return await currentUser() != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<SeatNixUser?> currentUser() async {
    try {
      final user = await AppwriteBackend.account.get();
      if (!user.emailVerification) {
        try {
          await AppwriteBackend.account.deleteSession(sessionId: 'current');
        } on AppwriteException {
          // The next login will still be gated by the verification check.
        }
        cachedUser = null;
        return null;
      }
      await _syncRoleFromPrefs(user);
      return _cacheUser(user);
    } on AppwriteException catch (e) {
      if (e.code == 401) return null;
      throw AuthException(e.message ?? 'Could not load your account.');
    }
  }

  /// The account's saved role is authoritative; the device copy is only an
  /// offline fallback.
  Future<void> _syncRoleFromPrefs(appwrite_models.User user) async {
    final prefs = user.prefs.data;
    final role = prefs['accountRole'] == 'driver'
        ? AccountRole.driver
        : AccountRole.passenger;
    await roleController.save(
      role,
      licenseNumber: prefs['driverLicense'] as String?,
      plateNumber: prefs['driverPlate'] as String?,
      busModel: prefs['driverBusModel'] as String?,
    );
  }

  SeatNixUser _cacheUser(appwrite_models.User user) {
    final profile = SeatNixUser(
      id: user.$id,
      name: user.name,
      email: user.email,
      phoneNumber: user.prefs.data['phone_number'] as String? ?? user.phone,
      emailVerified: user.emailVerification,
    );
    cachedUser = profile;
    return profile;
  }

  @override
  Future<void> verifyEmailLink({
    required String userId,
    required String secret,
  }) async {
    try {
      await AppwriteBackend.account.updateEmailVerification(
        userId: userId,
        secret: secret,
      );
    } on AppwriteException catch (e) {
      throw AuthException(
        e.message ?? 'This verification link is invalid or has expired.',
      );
    }
  }

  @override
  Future<void> verifyEmailCode({
    required String userId,
    required String code,
  }) async {
    try {
      await AppwriteBackend.account.updateEmailVerificationOTP(
        userId: userId,
        secret: code.trim(),
      );
    } on AppwriteException catch (e) {
      throw AuthException(
        e.message ?? 'The verification code is invalid or expired.',
      );
    }
  }

  @override
  Future<Uint8List?> currentAvatar() async {
    // Reuse the decoded bytes only for the signed-in user.
    if (cachedAvatar != null && _cachedAvatarUserId == cachedUser?.id) {
      return cachedAvatar;
    }
    try {
      final user = await AppwriteBackend.account.get();
      final fileId = user.prefs.data['avatarFileId'] as String?;
      if (fileId == null || fileId.isEmpty) {
        cachedAvatar = null;
        _cachedAvatarUserId = null;
        return null;
      }
      final bytes = await AppwriteBackend.storage.getFileView(
        bucketId: AppwriteConfig.avatarBucketId,
        fileId: fileId,
      );
      cachedAvatar = bytes;
      _cachedAvatarUserId = cachedUser?.id;
      return bytes;
    } on AppwriteException {
      return null;
    }
  }

  @override
  Future<void> updateProfile({
    required String username,
    required String phoneNumber,
  }) async {
    try {
      final user = await AppwriteBackend.account.get();
      await AppwriteBackend.account.updateName(name: username.trim());
      await AppwriteBackend.account.updatePrefs(
        prefs: {...user.prefs.data, 'phone_number': phoneNumber.trim()},
      );
      await currentUser();
    } on AppwriteException catch (e) {
      throw AuthException(e.message ?? 'Could not update your profile.');
    }
  }

  @override
  Future<String> updateAvatar({
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      throw const AuthException('Choose an image smaller than 5 MB.');
    }
    try {
      final user = await AppwriteBackend.account.get();
      final oldFileId = user.prefs.data['avatarFileId'] as String?;
      final isPng = contentType.toLowerCase() == 'image/png';
      final file = await AppwriteBackend.storage.createFile(
        bucketId: AppwriteConfig.avatarBucketId,
        fileId: ID.unique(),
        file: InputFile.fromBytes(
          bytes: bytes,
          filename: isPng ? 'avatar.png' : 'avatar.jpg',
          contentType: isPng ? 'image/png' : 'image/jpeg',
        ),
        permissions: [
          Permission.read(Role.user(user.$id)),
          Permission.update(Role.user(user.$id)),
          Permission.delete(Role.user(user.$id)),
        ],
      );
      await AppwriteBackend.account.updatePrefs(
        prefs: {...user.prefs.data, 'avatarFileId': file.$id},
      );
      if (oldFileId != null && oldFileId.isNotEmpty) {
        try {
          await AppwriteBackend.storage.deleteFile(
            bucketId: AppwriteConfig.avatarBucketId,
            fileId: oldFileId,
          );
        } on AppwriteException {
          // A stale photo should not prevent the profile update from succeeding.
        }
      }
      // Use the bytes just uploaded so the new avatar appears immediately.
      cachedAvatar = bytes;
      _cachedAvatarUserId = cachedUser?.id;
      return file.$id;
    } on AppwriteException catch (e) {
      throw AuthException(e.message ?? 'Could not upload your photo.');
    }
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    try {
      final token = await AppwriteBackend.account.createRecoveryOTP(
        email: email.trim(),
      );
      _recoveryUserId = token.userId;
      _recoveryEmail = email.trim().toLowerCase();
      _recoveryCode = null;
    } on AppwriteException catch (e) {
      throw AuthException(e.message ?? 'Could not send the recovery code.');
    }
  }

  @override
  Future<void> verifyRecoveryCode({
    required String email,
    required String code,
  }) async {
    if (email.trim().isEmpty) {
      throw const AuthException('Enter the email address used for recovery.');
    }
    if (_recoveryUserId == null) {
      throw const AuthException('Request a new recovery code and try again.');
    }
    if (_recoveryEmail != email.trim().toLowerCase()) {
      throw const AuthException(
        'This code was sent to a different email. Enter the address used for recovery.',
      );
    }
    _recoveryCode = code.trim();
  }

  @override
  Future<void> updatePassword({required String password}) async {
    final userId = _recoveryUserId;
    final code = _recoveryCode;
    if (userId == null || code == null) {
      throw const AuthException('Request and enter a recovery code first.');
    }
    try {
      await AppwriteBackend.account.updateRecoveryOTP(
        userId: userId,
        secret: code,
        password: password,
      );
      _recoveryUserId = null;
      _recoveryCode = null;
    } on AppwriteException catch (e) {
      throw AuthException(e.message ?? 'Could not reset your password.');
    }
  }

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      await AppwriteBackend.account.updatePassword(
        password: newPassword,
        oldPassword: oldPassword,
      );
    } on AppwriteException catch (e) {
      throw AuthException(friendlyAuthMessage(e));
    }
  }

  @override
  Future<void> saveAccountRole(AccountRole role) async {
    try {
      final user = await AppwriteBackend.account.get();
      await AppwriteBackend.account.updatePrefs(
        prefs: {
          ...user.prefs.data,
          'accountRole': role.name,
          'isDriver': role == AccountRole.driver,
          if (role == AccountRole.passenger) ...{
            'driverLicense': '',
            'driverPlate': '',
            'driverBusModel': '',
          },
        },
      );
    } on AppwriteException {
      // Local role cache is still used when the backend is unreachable.
    }
  }

  @override
  Future<void> saveDriverProfile({
    required String licenseNumber,
    required String plateNumber,
    required String busModel,
  }) async {
    try {
      final user = await AppwriteBackend.account.get();
      await AppwriteBackend.account.updatePrefs(
        prefs: {
          ...user.prefs.data,
          'driverLicense': licenseNumber,
          'driverPlate': plateNumber,
          'driverBusModel': busModel,
        },
      );
    } on AppwriteException {
      // Local driver profile cache is still used when offline.
    }
  }
}
