import 'dart:async';

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/role_store.dart';
import '../widgets/auth_style.dart';
import 'driver_screen.dart';
import 'main_shell.dart';
import 'signin_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _animationDuration = Duration(milliseconds: 1200);
  static const _holdUntilNavigation = Duration(milliseconds: 2100);

  late final AnimationController _controller;
  late final Animation<double> _circleScale;
  late final Animation<double> _logoFade;
  late final Animation<Offset> _logoSlide;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _taglineFade;
  late final Future<SeatNixUser?> _sessionFuture;

  Timer? _navigationTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: _animationDuration,
    );

    _circleScale = Tween<double>(begin: 0.86, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.6, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.45, curve: Curves.easeOut),
    );
    _logoSlide = Tween<Offset>(begin: const Offset(-0.3, 0), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0, 0.6, curve: Curves.easeOutCubic),
          ),
        );
    _textFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.3, 0.72, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.3, 0.78, curve: Curves.easeOutCubic),
          ),
        );
    _taglineFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.55, 0.95, curve: Curves.easeOut),
    );

    // Check the session while the animation plays, so navigation is instant.
    _sessionFuture = _resolveSession();

    _controller.forward();
    _navigationTimer = Timer(_holdUntilNavigation, _openNextScreen);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// `inherit: false` keeps the brand on the platform default font in both
  /// languages, so the Urdu text-theme font cannot restyle the wordmark.
  static TextStyle _brandTextStyle(Color color) => TextStyle(
    color: color,
    fontSize: 42,
    fontWeight: FontWeight.w800,
    letterSpacing: -1,
    inherit: false,
  );

  Future<SeatNixUser?> _resolveSession() async {
    try {
      return await widget.authService.currentUser().timeout(
        const Duration(seconds: 3),
      );
    } catch (_) {
      return null;
    }
  }

  void _openNextScreen() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _openNextScreenForSession();
  }

  Future<void> _openNextScreenForSession() async {
    final user = await _sessionFuture;
    if (!mounted) return;
    final next = user == null
        ? SignInScreen(authService: widget.authService)
        : roleController.value == AccountRole.driver
        ? DriverScreen(authService: widget.authService)
        : MainShell(authService: widget.authService);

    // Fade the next screen in over the splash; no white gap in between.
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        barrierColor: Colors.transparent,
        pageBuilder: (_, _, _) => next,
        transitionDuration: const Duration(milliseconds: 350),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: screenBackground(context),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: _circleScale,
              child: Container(
                width: 320,
                height: 320,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accentColor(context).withValues(alpha: 0.07),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accentColor(context).withValues(alpha: 0.2),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor(context).withValues(alpha: 0.1),
                      blurRadius: 50,
                      spreadRadius: 6,
                    ),
                  ],
                ),
                child: FadeTransition(
                  opacity: _logoFade,
                  child: SlideTransition(
                    position: _logoSlide,
                    child: Image.asset(
                      'assets/images/seatnix-logo-transparent.png',
                      width: 300,
                      height: 196,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 34),
            FadeTransition(
              opacity: _textFade,
              child: SlideTransition(
                position: _textSlide,
                // A single LTR text run keeps the wordmark reading "SeatNix"
                // even under the Urdu (RTL) locale. Two Texts in a Row were
                // mirrored into "NixSeat" when the direction flipped.
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Seat',
                        style: _brandTextStyle(const Color(0xFF0B57A4)),
                      ),
                      TextSpan(
                        text: 'Nix',
                        style: _brandTextStyle(accentColor(context)),
                      ),
                    ],
                  ),
                  textDirection: TextDirection.ltr,
                ),
              ),
            ),
            const SizedBox(height: 11),
            FadeTransition(
              opacity: _taglineFade,
              child: Text(
                'PLAN  ·  BOOK  ·  RIDE',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: mutedText(context),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                  inherit: false,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
