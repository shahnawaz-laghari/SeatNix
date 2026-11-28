import 'package:flutter/material.dart' hide Text;

import '../services/active_journey.dart';
import '../services/auth_service.dart';
import '../services/role_store.dart';
import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';
import 'driver_edit_profile_screen.dart';
import 'map_screen.dart';
import 'signin_screen.dart';

class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  AuthService get authService => widget.authService;

  Future<void> _editProfile() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DriverEditProfileScreen(authService: authService),
      ),
    );
    if (saved == true && mounted) setState(() {});
  }

  Future<void> _logout(BuildContext context) async {
    await authService.logout();
    await roleController.clear();
    resetActiveJourney();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => SignInScreen(authService: authService)),
      (route) => false,
    );
  }

  Widget _infoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 18, color: accentColor(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tr(label),
              style: TextStyle(color: mutedText(context), fontSize: 13),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: Directionality.of(context) == TextDirection.rtl
                  ? TextAlign.start
                  : TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: primaryText(context),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AppwriteAuthService.cachedUser;
    final name = user?.name ?? '-';
    final journey = activeJourney.value;
    final assignedRoute = journey != null
        ? '${journey.from}  →  ${journey.to}'
        : tr('No trip assigned yet');

    return Scaffold(
      backgroundColor: screenBackground(context),
      appBar: AppBar(
        backgroundColor: screenBackground(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.edit_outlined, color: primaryText(context)),
            tooltip: tr('Edit driver profile'),
            onPressed: _editProfile,
          ),
        ],
        title: Text(
          tr('Driver dashboard'),
          style: TextStyle(
            color: primaryText(context),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: accentColor(context).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(appCardRadius),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: accentColor(context),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.directions_bus_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              color: primaryText(context),
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr('Driver account'),
                            style: TextStyle(
                              color: mutedText(context),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBackground(context),
                  borderRadius: BorderRadius.circular(appCardRadius),
                  border: Border.fromBorderSide(appCardBorder(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Your bus details'),
                      style: TextStyle(
                        color: primaryText(context),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _infoRow(
                      context,
                      Icons.badge_outlined,
                      'License no',
                      roleController.licenseNumber ?? '-',
                    ),
                    _infoRow(
                      context,
                      Icons.credit_card_outlined,
                      'Number plate',
                      roleController.plateNumber ?? '-',
                    ),
                    _infoRow(
                      context,
                      Icons.directions_bus_outlined,
                      'Bus model',
                      roleController.busModel ?? '-',
                    ),
                    _infoRow(
                      context,
                      Icons.route_outlined,
                      'Route',
                      assignedRoute,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MapScreen(authService: authService),
                  ),
                ),
                icon: const Icon(Icons.map_outlined, size: 19),
                label: Text(tr('Open live route')),
                style: FilledButton.styleFrom(
                  backgroundColor: accentColor(context),
                  foregroundColor: buttonTextColor(context),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(appButtonRadius),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout_rounded, size: 19),
                label: Text(tr('Log out')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFE23B3B),
                  side: BorderSide(
                    color: const Color(0xFFE23B3B).withValues(alpha: 0.6),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(appButtonRadius),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
