import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:image_picker/image_picker.dart';

import '../services/active_journey.dart';
import '../services/auth_service.dart';
import '../services/role_store.dart';
import '../services/settings_store.dart';
import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'notifications_screen.dart';
import 'payment_details_screen.dart';
import 'travel_history_screen.dart';
import 'signin_screen.dart';

const _logoutColor = Color(0xFFE23B3B);

const _headerHeight = 184.0;
const _panelTop = 138.0;
const _avatarSize = 116.0;

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _uploadingAvatar = false;
  bool _showPhone = false;

  bool get _supportsCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _refreshAccount();
  }

  Future<void> _refreshAccount() async {
    final showPhone = await SettingsStore.showPhone;
    if (mounted && _showPhone != showPhone) {
      setState(() => _showPhone = showPhone);
    }
    try {
      await widget.authService.currentUser();
      await widget.authService.currentAvatar();
    } on AuthException {
      // Keep the profile screen available with placeholders when offline.
    }
  }

  Future<void> _togglePhoneVisibility() async {
    final value = !_showPhone;
    setState(() => _showPhone = value);
    await SettingsStore.write(SettingsStore.showPhoneKey, value);
  }

  Future<void> _logout(BuildContext context) async {
    await widget.authService.logout();
    await roleController.clear();
    resetActiveJourney();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => SignInScreen(authService: widget.authService),
      ),
      (route) => false,
    );
  }

  Future<void> _showPhotoOptions(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_supportsCamera)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take photo'),
                onTap: () {
                  _pickAndUpload(context, ImageSource.camera);
                  Navigator.of(sheetContext).pop();
                },
              ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                _pickAndUpload(context, ImageSource.gallery);
                Navigator.of(sheetContext).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUpload(BuildContext context, ImageSource source) async {
    final XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Could not open the picker: {error}', {'error': '$e'}),
          ),
        ),
      );
      return;
    }
    if (picked == null) return;

    setState(() => _uploadingAvatar = true);
    try {
      final bytes = await picked.readAsBytes();
      await widget.authService.updateAvatar(
        bytes: bytes,
        contentType: picked.mimeType ?? 'image/jpeg',
      );
      await widget.authService.currentAvatar();
      if (mounted) setState(() {});
    } on AuthException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Widget _avatarPlaceholder() {
    return Container(
      color: subtleFill(context),
      child: Icon(Icons.person_rounded, size: 58, color: mutedText(context)),
    );
  }

  Widget _avatarImage(Uint8List? bytes) {
    if (bytes == null) return _avatarPlaceholder();
    return RepaintBoundary(
      child: Image.memory(
        bytes,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _avatarPlaceholder(),
      ),
    );
  }

  Widget _avatar() {
    final tint = accentColor(context);
    return SizedBox(
      width: _avatarSize,
      height: _avatarSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _uploadingAvatar ? null : () => _showPhotoOptions(context),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: subtleFill(context),
                  shape: BoxShape.circle,
                  border: Border.all(color: dividerColor(context), width: 3),
                ),
                child: ClipOval(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _avatarImage(AppwriteAuthService.cachedAvatar),
                      if (_uploadingAvatar)
                        Container(
                          color: Colors.black26,
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.directional(
            textDirection: Directionality.of(context),
            end: 0,
            bottom: 0,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tint,
                shape: BoxShape.circle,
                border: Border.all(color: cardBackground(context), width: 3),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditProfile(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(authService: widget.authService),
      ),
    );
    if (saved == true && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = AppwriteAuthService.cachedUser;
    final name = user?.name ?? '-';
    final email = user?.email ?? '-';
    final phone = _showPhone ? (user?.phoneNumber ?? '-') : 'Hidden';
    final verified = user?.emailVerified ?? false;

    return Scaffold(
      backgroundColor: screenBackground(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(height: _headerHeight, color: accentColor(context)),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  textDirection: Directionality.of(context),
                  children: [
                    IconButton(
                      icon: Icon(
                        directionalBackIcon(context),
                        textDirection: TextDirection.ltr,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: Text(
                        'My Profile',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Colors.white,
                      ),
                      tooltip: tr('Edit Profile'),
                      onPressed: () => _openEditProfile(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: _panelTop,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: cardBackground(context),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    _avatarSize / 2 + 20,
                    20,
                    20,
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            children: [
                              Text(
                                name,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: primaryText(context),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.mail_outline_rounded,
                                    size: 13,
                                    color: mutedText(context),
                                  ),
                                  const SizedBox(width: 5),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth:
                                          MediaQuery.sizeOf(context).width -
                                          110,
                                    ),
                                    child: Text(
                                      email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: mutedText(context),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  if (verified) ...[
                                    const SizedBox(width: 6),
                                    Tooltip(
                                      message: tr('Email verified'),
                                      child: Icon(
                                        Icons.verified_rounded,
                                        size: 15,
                                        color: const Color(0xFF43A047),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 24),
                              const _SectionLabel('Account details'),
                              const SizedBox(height: 10),
                              Container(
                                decoration: BoxDecoration(
                                  color: cardBackground(context),
                                  borderRadius: BorderRadius.circular(
                                    appCardRadius,
                                  ),
                                  border: Border.fromBorderSide(
                                    appCardBorder(context),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  children: [
                                    _ProfileField(
                                      label: 'Name',
                                      value: name,
                                      icon: Icons.person_outline_rounded,
                                    ),
                                    Divider(
                                      height: 1,
                                      indent: 14,
                                      endIndent: 14,
                                      color: dividerColor(context),
                                    ),
                                    _ProfileField(
                                      label: 'Email',
                                      value: email,
                                      icon: Icons.mail_outline_rounded,
                                    ),
                                    Divider(
                                      height: 1,
                                      indent: 14,
                                      endIndent: 14,
                                      color: dividerColor(context),
                                    ),
                                    _ProfileField(
                                      label: 'Phone No',
                                      value: phone,
                                      icon: Icons.phone_outlined,
                                      trailing: IconButton(
                                        tooltip: _showPhone
                                            ? tr('Hide phone number')
                                            : tr('Show phone number'),
                                        icon: Icon(
                                          _showPhone
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          size: 19,
                                          color: mutedText(context),
                                        ),
                                        onPressed: _togglePhoneVisibility,
                                      ),
                                    ),
                                    Divider(
                                      height: 1,
                                      indent: 14,
                                      endIndent: 14,
                                      color: dividerColor(context),
                                    ),
                                    _ProfileField(
                                      label: 'Password',
                                      value: '\u2022' * 10,
                                      icon: Icons.lock_outline_rounded,
                                      trailing: Text(
                                        'Change',
                                        style: TextStyle(
                                          color: accentColor(context),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ChangePasswordScreen(
                                            authService: widget.authService,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              const _SectionLabel('More'),
                              const SizedBox(height: 10),
                              Container(
                                decoration: BoxDecoration(
                                  color: cardBackground(context),
                                  borderRadius: BorderRadius.circular(
                                    appCardRadius,
                                  ),
                                  border: Border.fromBorderSide(
                                    appCardBorder(context),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  children: [
                                    _MenuRow(
                                      title: 'Payment Details',
                                      icon: Icons.payment_outlined,
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const PaymentDetailsScreen(),
                                        ),
                                      ),
                                    ),
                                    Divider(
                                      height: 1,
                                      color: dividerColor(context),
                                    ),
                                    _MenuRow(
                                      title: 'Travel history',
                                      icon: Icons.history_rounded,
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const TravelHistoryScreen(),
                                        ),
                                      ),
                                    ),
                                    Divider(
                                      height: 1,
                                      color: dividerColor(context),
                                    ),
                                    _MenuRow(
                                      title: 'Notifications',
                                      icon: Icons.notifications_none_rounded,
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const NotificationsScreen(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => _logout(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _logoutColor,
                            side: BorderSide(
                              color: _logoutColor.withValues(alpha: 0.6),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                appButtonRadius,
                              ),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.logout_rounded, size: 18),
                              SizedBox(width: 8),
                              Text(
                                'Log out',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: _panelTop - _avatarSize / 2,
            left: 0,
            right: 0,
            child: Center(child: _avatar()),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: accentColor(context),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          tr(label).toUpperCase(),
          style: TextStyle(
            color: accentColor(context),
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.label,
    required this.value,
    required this.icon,
    this.trailing,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tint = accentColor(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: tint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(color: mutedText(context), fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: primaryText(context),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
            if (onTap != null && trailing == null) ...[
              const SizedBox(width: 4),
              Icon(
                directionalChevronIcon(context),
                textDirection: TextDirection.ltr,
                size: 18,
                color: mutedText(context),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = accentColor(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: tint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: primaryText(context),
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              directionalChevronIcon(context),
              textDirection: TextDirection.ltr,
              size: 18,
              color: mutedText(context),
            ),
          ],
        ),
      ),
    );
  }
}
