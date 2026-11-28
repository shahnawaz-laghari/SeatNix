import 'package:flutter/material.dart' hide Text;
import 'package:package_info_plus/package_info_plus.dart';

import '../services/error_notifier.dart';
import '../services/language.dart';
import '../services/settings_store.dart';
import '../services/theme_controller.dart';
import '../services/auth_service.dart';
import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';
import 'change_password_screen.dart';
import 'customer_service_screen.dart';
import 'about_sheet.dart';
import 'legal_screens.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushNotifications = true;
  bool _emailNotifications = false;
  bool _showPhone = false;
  String _version = '1.0.0';

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final results = await Future.wait([
      SettingsStore.pushNotifications,
      SettingsStore.emailNotifications,
      SettingsStore.showPhone,
      PackageInfo.fromPlatform(),
    ]);
    if (!mounted) return;
    setState(() {
      _pushNotifications = results[0] as bool;
      _emailNotifications = results[1] as bool;
      _showPhone = results[2] as bool;
      _version = (results[3] as PackageInfo).version;
    });
  }

  Future<void> _setPush(bool value) async {
    setState(() => _pushNotifications = value);
    await SettingsStore.write(SettingsStore.pushNotificationsKey, value);
    ErrorNotifier.setPushEnabled(value);
  }

  Future<void> _setEmail(bool value) async {
    setState(() => _emailNotifications = value);
    await SettingsStore.write(SettingsStore.emailNotificationsKey, value);
  }

  Future<void> _setShowPhone(bool value) async {
    setState(() => _showPhone = value);
    await SettingsStore.write(SettingsStore.showPhoneKey, value);
  }

  void _showAbout() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardBackground(dialogContext),
        title: Text(
          'SeatNix',
          style: TextStyle(color: primaryText(dialogContext)),
        ),
        content: Text(
          '${tr('Version')} $_version\n${tr('Plan. Book. Ride.')}',
          style: TextStyle(color: mutedText(dialogContext)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _setDarkMode(bool value) {
    return themeController.setThemeMode(
      value ? ThemeMode.dark : ThemeMode.light,
    );
  }

  Future<void> _chooseLanguage() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(tr('Choose language')),
        children: [
          for (final option in const [
            (languageEnglish, 'English'),
            (languageUrdu, 'اردو'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(option.$1),
              child: Row(
                children: [
                  Icon(
                    option.$1 == languageController.value
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: accentColor(context),
                  ),
                  const SizedBox(width: 12),
                  Text(option.$2),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null || selected == languageController.value) return;
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    await languageController.setLanguage(selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: screenBackground(context),
      appBar: AppBar(
        backgroundColor: screenBackground(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Settings',
          style: TextStyle(
            color: primaryText(context),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          const _SectionTitle(
            'Notifications',
            icon: Icons.notifications_active_outlined,
          ),
          _SwitchRow(
            title: 'Push notifications',
            subtitle: 'Trip updates and seat alerts',
            icon: Icons.notifications_none_rounded,
            value: _pushNotifications,
            onChanged: _setPush,
          ),
          _SwitchRow(
            title: 'Email notifications',
            subtitle: 'Booking receipts and news',
            icon: Icons.mail_outline_rounded,
            value: _emailNotifications,
            onChanged: _setEmail,
          ),
          const _SectionTitle('Privacy', icon: Icons.shield_outlined),
          _SwitchRow(
            title: 'Show phone number',
            subtitle: 'Let drivers see your phone number',
            icon: Icons.phone_iphone_rounded,
            value: _showPhone,
            onChanged: _setShowPhone,
          ),
          _NavRow(
            title: 'Change password',
            icon: Icons.lock_reset_rounded,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    ChangePasswordScreen(authService: widget.authService),
              ),
            ),
          ),
          const _SectionTitle('Appearance', icon: Icons.palette_outlined),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeController,
            builder: (context, mode, _) {
              final dark =
                  mode == ThemeMode.dark ||
                  (mode == ThemeMode.system &&
                      MediaQuery.platformBrightnessOf(context) ==
                          Brightness.dark);
              return _SwitchRow(
                title: tr(dark ? 'Dark mode' : 'Light mode'),
                subtitle: tr(
                  dark
                      ? 'Dark theme is currently applied'
                      : 'Light theme is currently applied',
                ),
                icon: dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                value: dark,
                onChanged: _setDarkMode,
              );
            },
          ),
          const _SectionTitle('Support', icon: Icons.support_agent_rounded),
          _NavRow(
            title: 'Customer service',
            icon: Icons.headset_mic_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CustomerServiceScreen()),
            ),
          ),
          const _SectionTitle('General', icon: Icons.tune_rounded),
          _NavRow(
            title: 'Language',
            icon: Icons.translate_rounded,
            trailingText: isUrdu ? 'اردو' : 'English',
            onTap: _chooseLanguage,
          ),
          _NavRow(
            title: 'Privacy policy',
            icon: Icons.privacy_tip_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const LegalDocumentScreen(
                  titleKey: 'Privacy policy',
                  sections: privacyPolicySections,
                ),
              ),
            ),
          ),
          _NavRow(
            title: 'Terms of service',
            icon: Icons.description_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const LegalDocumentScreen(
                  titleKey: 'Terms of service',
                  sections: termsSections,
                ),
              ),
            ),
          ),
          const _SectionTitle('About', icon: Icons.info_outline_rounded),
          _NavRow(
            title: 'About SeatNix',
            icon: Icons.groups_outlined,
            trailingText: 'Team & story',
            onTap: () => showAboutSheet(context, version: _version),
          ),
          _NavRow(
            title: 'App version',
            icon: Icons.verified_outlined,
            trailingText: _version,
            onTap: _showAbout,
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 15, color: accentColor(context)),
          const SizedBox(width: 7),
          Text(
            tr(title).toUpperCase(),
            style: TextStyle(
              color: accentColor(context),
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final tint = accentColor(context);
    const size = 40.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: animation,
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Icon(icon, key: ValueKey(icon), size: size * 0.5, color: tint),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeThumbColor: Colors.white,
          activeTrackColor: accentColor(context),
          secondary: _SettingsIcon(icon: icon),
          title: Text(
            title,
            style: TextStyle(
              color: primaryText(context),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(color: mutedText(context), fontSize: 13),
          ),
          value: value,
          onChanged: onChanged,
        ),
        Divider(height: 1, color: dividerColor(context)),
      ],
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.title,
    required this.icon,
    this.trailingText,
    this.onTap,
  });

  final String title;
  final IconData icon;
  final String? trailingText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                _SettingsIcon(icon: icon),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: primaryText(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (trailingText != null) ...[
                  Text(
                    trailingText!,
                    style: TextStyle(color: mutedText(context), fontSize: 15),
                  ),
                  const SizedBox(width: 4),
                ],
                if (onTap != null)
                  Icon(
                    directionalChevronIcon(context),
                    textDirection: TextDirection.ltr,
                    color: mutedText(context),
                  ),
              ],
            ),
          ),
        ),
        Divider(height: 1, color: dividerColor(context)),
      ],
    );
  }
}
