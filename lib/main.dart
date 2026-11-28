import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'dev/screenshot_routes.dart';
import 'screens/splash_screen.dart';
import 'screens/email_verification_link_screen.dart';
import 'services/auth_service.dart';
import 'services/appwrite_backend.dart';
import 'services/error_notifier.dart';
import 'services/language.dart';
import 'services/role_store.dart';
import 'services/settings_store.dart';
import 'services/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initializes the Appwrite client with the public endpoint/project ID.
  // Never place an Appwrite server API key in a mobile app.
  AppwriteBackend.client;
  await languageController.load();
  await roleController.load();
  await themeController.load();
  ErrorNotifier.setPushEnabled(await SettingsStore.pushNotifications);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Keep one service instance across rebuilds instead of recreating it on
  // every theme/language update.
  static final AuthService _authService = AppwriteAuthService();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: languageController,
      builder: (context, language, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: themeController,
          builder: (context, themeMode, _) {
            final lightTheme = _buildTheme(Brightness.light);
            final darkTheme = _buildTheme(Brightness.dark);
            final authService = _authService;
            final query = Uri.base.queryParameters;
            final verificationUserId = query['userId'];
            final verificationSecret = query['secret'];
            final screenshot = kDebugMode ? query['screen'] : null;
            final preview = screenshot == null
                ? null
                : screenshotScreen(screenshot, authService);
            final Widget startScreen;
            if (preview != null) {
              startScreen = preview;
            } else if (kIsWeb &&
                verificationUserId != null &&
                verificationSecret != null) {
              startScreen = EmailVerificationLinkScreen(
                authService: authService,
                userId: verificationUserId,
                secret: verificationSecret,
              );
            } else {
              startScreen = SplashScreen(authService: authService);
            }
            return MaterialApp(
              // Only language changes rebuild the navigation stack so Text
              // widgets re-translate. Theme changes update MaterialApp in place.
              key: ValueKey(language),
              title: 'SeatNix',
              debugShowCheckedModeBanner: false,
              locale: Locale(language),
              supportedLocales: const [Locale('en'), Locale('ur')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: _withLanguageFont(lightTheme, language),
              darkTheme: _withLanguageFont(darkTheme, language),
              themeMode: themeMode,
              // Animate color changes so switching theme is smooth instead of
              // swapping every surface in a single jarring frame.
              builder: (context, child) => AnimatedTheme(
                data: Theme.of(context),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                child: child ?? const SizedBox.shrink(),
              ),
              home: startScreen,
            );
          },
        );
      },
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF121416) : Colors.white;
    // Cards, sheets and dialogs share the screen surface in dark mode.
    final card = surface;
    final subtle = dark ? const Color(0xFF1E2326) : const Color(0xFFF5F7F6);
    final text = dark ? const Color(0xFFF2F5F4) : const Color(0xFF0E2E2B);
    final muted = dark ? const Color(0xFF9AA3A1) : const Color(0xFF8A9391);
    final accent = dark ? const Color(0xFFD48300) : const Color(0xFFF5A00D);
    final onAccent = dark ? const Color(0xFF14181A) : Colors.white;
    final hairline = dark ? const Color(0xFF2A3134) : const Color(0xFFE6E9E8);
    const fieldRadius = BorderRadius.all(Radius.circular(12));
    final flatField = OutlineInputBorder(
      borderRadius: fieldRadius,
      borderSide: BorderSide.none,
    );

    return ThemeData(
      brightness: brightness,
      // Drive cursor, selection, switch and indicator colors from the app
      // accent instead of a default seed that ignores the chosen theme.
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: accent,
            brightness: brightness,
          ).copyWith(
            primary: accent,
            onPrimary: onAccent,
            surface: surface,
            onSurface: text,
          ),
      scaffoldBackgroundColor: surface,
      canvasColor: surface,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: text),
      ),
      dividerTheme: DividerThemeData(color: hairline, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          disabledBackgroundColor: accent.withValues(alpha: 0.5),
          disabledForegroundColor: onAccent.withValues(alpha: 0.7),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: BorderSide(color: hairline),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: subtle,
        border: flatField,
        enabledBorder: flatField,
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: accent, width: 1.3),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: accent,
        side: BorderSide(color: hairline),
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: TextStyle(
          color: text,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark
            ? const Color(0xFF262C2F)
            : const Color(0xFF1E2326),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        modalBackgroundColor: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: accent,
        unselectedLabelColor: muted,
        indicatorColor: accent,
        dividerColor: hairline,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      listTileTheme: ListTileThemeData(iconColor: muted, textColor: text),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accent : null,
        ),
      ),
    );
  }

  ThemeData _withLanguageFont(ThemeData theme, String language) {
    if (language != languageUrdu) return theme;
    return theme.copyWith(
      textTheme: theme.textTheme.apply(
        fontFamily: GoogleFonts.notoSansArabic().fontFamily,
      ),
    );
  }
}
