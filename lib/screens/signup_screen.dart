import 'package:flutter/material.dart' hide Text;

import '../services/auth_service.dart';
import '../services/role_store.dart';
import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';
import '../widgets/role_selector.dart';
import 'email_verification_code_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({
    super.key,
    required this.authService,
    this.role = AccountRole.passenger,
  });

  final AuthService authService;
  final AccountRole role;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _licenseController = TextEditingController();
  final _plateController = TextEditingController();
  final _busModelController = TextEditingController();
  late AccountRole _role;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _role = widget.role;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _licenseController.dispose();
    _plateController.dispose();
    _busModelController.dispose();
    super.dispose();
  }

  String? _localError() {
    final username = _usernameController.text.trim();
    if (username.isEmpty) return 'Please enter a username';
    if (username.length < 3) return 'Username must be at least 3 characters';
    if (!RegExp(r'^[\p{L}\p{N}_\s]+$', unicode: true).hasMatch(username)) {
      return 'Use only letters, numbers, spaces and underscores';
    }
    final email = _emailController.text.trim();
    if (email.isEmpty) return 'Please enter your email';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address, like name@example.com.';
    }
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) return 'Please enter your phone number';
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone)) {
      return 'Please enter a valid phone number';
    }
    if (_role == AccountRole.driver) {
      if (_licenseController.text.trim().isEmpty) {
        return 'Please enter your license number';
      }
      if (_plateController.text.trim().isEmpty) {
        return 'Please enter your bus number plate';
      }
      if (_busModelController.text.trim().isEmpty) {
        return 'Please enter your bus model';
      }
    }
    if (_passwordController.text.isEmpty) return 'Please enter a password';
    if (_passwordController.text.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (_confirmController.text != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      final localError = _localError();
      if (localError != null) showAuthError(context, localError);
      return;
    }

    setState(() => _isLoading = true);
    final license = _licenseController.text.trim();
    final plate = _plateController.text.trim();
    final model = _busModelController.text.trim();
    try {
      // Cache locally first; the backend write happens inside signUp() while
      // the temporary sign-up session is still valid.
      await roleController.save(
        _role,
        licenseNumber: _role == AccountRole.driver ? license : null,
        plateNumber: _role == AccountRole.driver ? plate : null,
        busModel: _role == AccountRole.driver ? model : null,
      );
      final result = await widget.authService.signUp(
        username: _usernameController.text,
        phoneNumber: _phoneController.text,
        email: _emailController.text,
        password: _passwordController.text,
        role: _role,
        licenseNumber: _role == AccountRole.driver ? license : null,
        plateNumber: _role == AccountRole.driver ? plate : null,
        busModel: _role == AccountRole.driver ? model : null,
      );
      if (!mounted) return;
      if (result.requiresCode) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => EmailVerificationCodeScreen(
              authService: widget.authService,
              userId: result.userId!,
              role: _role,
            ),
          ),
        );
        return;
      }
      Navigator.of(context).pop(result);
    } on AuthException catch (e) {
      if (!mounted) return;
      showAuthError(context, e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _driverField(
    BuildContext context, {
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    required TextStyle labelStyle,
    required String? Function(String?) validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr(label), style: labelStyle),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          textInputAction: TextInputAction.next,
          decoration: authFieldDecoration(context, hint: hint, icon: icon),
          validator: validator,
        ),
      ],
    );
  }

  Widget _visibilityToggle(bool obscured, VoidCallback onPressed) {
    return IconButton(
      icon: Icon(
        obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        color: primaryText(context),
      ),
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      color: primaryText(context),
      fontSize: 14,
      fontWeight: FontWeight.w500,
    );
    final helperStyle = TextStyle(color: mutedText(context), fontSize: 12);

    return Scaffold(
      backgroundColor: screenBackground(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 48),
                Text(
                  tr(
                    _role == AccountRole.driver
                        ? 'Driver registration'
                        : 'Create an account',
                  ),
                  style: TextStyle(
                    color: primaryText(context),
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Enter your account details below or ',
                      style: TextStyle(color: mutedText(context), fontSize: 15),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Text(
                        'sign in',
                        style: TextStyle(
                          color: accentColor(context),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 24),
                RoleSelector(
                  role: _role,
                  onChanged: (role) => setState(() => _role = role),
                ),
                SizedBox(height: 24),
                Text('Username', style: labelStyle),
                SizedBox(height: 8),
                TextFormField(
                  controller: _usernameController,
                  textInputAction: TextInputAction.next,
                  autofillHints: [AutofillHints.username],
                  decoration: authFieldDecoration(
                    context,
                    hint: 'Choose a username',
                    icon: Icons.person_outline,
                  ),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty) return tr('Please enter a username');
                    if (v.length < 3) {
                      return tr('Username must be at least 3 characters');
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
                SizedBox(height: 20),
                Text('Email', style: labelStyle),
                SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: [AutofillHints.email],
                  decoration: authFieldDecoration(
                    context,
                    hint: 'you@example.com',
                    icon: Icons.mail_outline,
                  ),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty) return tr('Please enter your email');
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
                      return tr(
                        'Enter a valid email address, like name@example.com.',
                      );
                    }
                    return null;
                  },
                ),
                SizedBox(height: 20),
                Text('Phone No', style: labelStyle),
                SizedBox(height: 8),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  autofillHints: [AutofillHints.telephoneNumber],
                  decoration: authFieldDecoration(
                    context,
                    hint: '+92 300 1234567',
                    icon: Icons.phone_outlined,
                  ),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty) return tr('Please enter your phone number');
                    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(v)) {
                      return tr('Please enter a valid phone number');
                    }
                    return null;
                  },
                ),
                if (_role == AccountRole.driver) ...[
                  SizedBox(height: 20),
                  _driverField(
                    context,
                    label: 'License no',
                    hint: 'DL-1234567890',
                    icon: Icons.badge_outlined,
                    controller: _licenseController,
                    labelStyle: labelStyle,
                    validator: (value) => value?.trim().isEmpty ?? true
                        ? tr('Please enter your license number')
                        : null,
                  ),
                  SizedBox(height: 20),
                  _driverField(
                    context,
                    label: 'Number plate',
                    hint: 'GK-1234',
                    icon: Icons.credit_card_outlined,
                    controller: _plateController,
                    labelStyle: labelStyle,
                    validator: (value) => value?.trim().isEmpty ?? true
                        ? tr('Please enter your bus number plate')
                        : null,
                  ),
                  SizedBox(height: 20),
                  _driverField(
                    context,
                    label: 'Bus model',
                    hint: 'e.g. Volvo 9700',
                    icon: Icons.directions_bus_outlined,
                    controller: _busModelController,
                    labelStyle: labelStyle,
                    validator: (value) => value?.trim().isEmpty ?? true
                        ? tr('Please enter your bus model')
                        : null,
                  ),
                ],
                SizedBox(height: 20),
                Text('Password', style: labelStyle),
                SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  autofillHints: [AutofillHints.newPassword],
                  decoration: authFieldDecoration(
                    context,
                    hint: 'Create a password',
                    icon: Icons.lock_outline,
                    suffixIcon: _visibilityToggle(
                      _obscurePassword,
                      () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return tr('Please enter a password');
                    }
                    if (value.length < 8) {
                      return tr('Password must be at least 8 characters');
                    }
                    return null;
                  },
                ),
                SizedBox(height: 6),
                Text('At least 8 characters', style: helperStyle),
                SizedBox(height: 14),
                Text('Confirm password', style: labelStyle),
                SizedBox(height: 8),
                TextFormField(
                  controller: _confirmController,
                  obscureText: _obscureConfirm,
                  decoration: authFieldDecoration(
                    context,
                    hint: 'Re-enter your password',
                    icon: Icons.lock_outline,
                    suffixIcon: _visibilityToggle(
                      _obscureConfirm,
                      () => setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                  validator: (value) {
                    if (value != _passwordController.text) {
                      return tr('Passwords do not match');
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) => _submit(),
                ),
                SizedBox(height: 32),
                FilledButton(
                  onPressed: _isLoading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor(context),
                    foregroundColor: buttonTextColor(context),
                    disabledBackgroundColor: accentColor(context)
                        .withValues(alpha: 0.6),
                    padding: EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: primaryText(context),
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.person_add_alt_1_outlined, size: 20),
                            SizedBox(width: 8),
                            Text('Sign Up'),
                          ],
                        ),
                ),
                SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
