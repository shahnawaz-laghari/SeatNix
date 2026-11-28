import 'package:flutter/material.dart' hide Text;

import '../services/auth_service.dart';
import '../services/role_store.dart';
import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';

class DriverEditProfileScreen extends StatefulWidget {
  const DriverEditProfileScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<DriverEditProfileScreen> createState() =>
      _DriverEditProfileScreenState();
}

class _DriverEditProfileScreenState extends State<DriverEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _licenseController;
  late final TextEditingController _plateController;
  late final TextEditingController _modelController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: AppwriteAuthService.cachedUser?.name ?? '',
    );
    _phoneController = TextEditingController(
      text: AppwriteAuthService.cachedUser?.phoneNumber ?? '',
    );
    _licenseController = TextEditingController(
      text: roleController.licenseNumber ?? '',
    );
    _plateController = TextEditingController(
      text: roleController.plateNumber ?? '',
    );
    _modelController = TextEditingController(
      text: roleController.busModel ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _licenseController.dispose();
    _plateController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  String? _required(String value, String message) =>
      value.trim().isEmpty ? tr(message) : null;

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final license = _licenseController.text.trim();
    final plate = _plateController.text.trim();
    final model = _modelController.text.trim();

    try {
      await widget.authService.updateProfile(
        username: name,
        phoneNumber: phone,
      );
      await roleController.save(
        AccountRole.driver,
        licenseNumber: license,
        plateNumber: plate,
        busModel: model,
      );
      await widget.authService.saveDriverProfile(
        licenseNumber: license,
        plateNumber: plate,
        busModel: model,
      );

      final user = AppwriteAuthService.cachedUser;
      if (user != null) {
        AppwriteAuthService.cachedUser = SeatNixUser(
          id: user.id,
          name: name,
          email: user.email,
          phoneNumber: phone,
          emailVerified: user.emailVerified,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      if (!mounted) return;
      showAuthError(context, e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _field(
    BuildContext context, {
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    String? Function(String?)? validator,
    TextInputAction action = TextInputAction.next,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(label),
          style: TextStyle(
            color: primaryText(context),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          textInputAction: action,
          validator: validator,
          decoration: authFieldDecoration(context, hint: hint, icon: icon),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: screenBackground(context),
      appBar: AppBar(
        backgroundColor: screenBackground(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(
          tr('Edit driver profile'),
          style: TextStyle(
            color: primaryText(context),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: accentColor(context).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(appCardRadius),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.directions_bus_rounded,
                        color: accentColor(context),
                        size: 26,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr('Driver account'),
                          style: TextStyle(
                            color: primaryText(context),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _field(
                  context,
                  label: 'Name',
                  hint: 'Your full name',
                  icon: Icons.person_outline,
                  controller: _nameController,
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty) return tr('Please enter your name');
                    if (v.length < 3) {
                      return tr('Name must be at least 3 characters');
                    }
                    if (!RegExp(
                      r'^[\p{L}\p{N}_\s]+$',
                      unicode: true,
                    ).hasMatch(v)) {
                      return tr(
                        'Use only letters, numbers, spaces and underscores',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                _field(
                  context,
                  label: 'Phone No',
                  hint: '+92 300 1234567',
                  icon: Icons.phone_outlined,
                  controller: _phoneController,
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty) return tr('Please enter your phone number');
                    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(v)) {
                      return tr('Please enter a valid phone number');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                _field(
                  context,
                  label: 'License no',
                  hint: 'DL-1234567890',
                  icon: Icons.badge_outlined,
                  controller: _licenseController,
                  validator: (value) => _required(
                    value ?? '',
                    'Please enter your license number',
                  ),
                ),
                const SizedBox(height: 20),
                _field(
                  context,
                  label: 'Number plate',
                  hint: 'GK-1234',
                  icon: Icons.credit_card_outlined,
                  controller: _plateController,
                  validator: (value) => _required(
                    value ?? '',
                    'Please enter your bus number plate',
                  ),
                ),
                const SizedBox(height: 20),
                _field(
                  context,
                  label: 'Bus model',
                  hint: 'e.g. Volvo 9700',
                  icon: Icons.directions_bus_outlined,
                  controller: _modelController,
                  validator: (value) =>
                      _required(value ?? '', 'Please enter your bus model'),
                  action: TextInputAction.done,
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _isSaving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor(context),
                    foregroundColor: buttonTextColor(context),
                    disabledBackgroundColor: accentColor(context)
                        .withValues(alpha: 0.6),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(appButtonRadius),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: _isSaving
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: buttonTextColor(context),
                          ),
                        )
                      : Text(tr('Save Changes')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
