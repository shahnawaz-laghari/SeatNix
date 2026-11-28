import 'package:flutter/material.dart';

import '../services/error_notifier.dart';
import '../services/language.dart';

bool isDarkMode(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// One dark surface for every screen, card, sheet and dialog so the app has
/// the same deep background as Settings instead of mixed dark shades.
const darkSurface = Color(0xFF121416);

Color screenBackground(BuildContext context) =>
    isDarkMode(context) ? darkSurface : Colors.white;

Color cardBackground(BuildContext context) =>
    isDarkMode(context) ? darkSurface : Colors.white;

Color primaryText(BuildContext context) =>
    isDarkMode(context) ? const Color(0xFFF2F5F4) : authTextColor;

Color mutedText(BuildContext context) =>
    isDarkMode(context) ? const Color(0xFF9AA3A1) : authMutedColor;

Color buttonTextColor(BuildContext context) =>
    isDarkMode(context) ? const Color(0xFF14181A) : Colors.white;

Color dividerColor(BuildContext context) =>
    isDarkMode(context) ? const Color(0xFF3A4245) : const Color(0xFFD5DAD9);

/// Flat surface used for filled inputs and quiet panels.
Color subtleFill(BuildContext context) =>
    isDarkMode(context) ? const Color(0xFF1E2326) : const Color(0xFFF5F7F6);

/// Shared geometry so screens read as one system.
const appCardRadius = 16.0;
const appFieldRadius = 12.0;
const appButtonRadius = 12.0;

/// Flat card edge: a single quiet hairline in both themes.
BorderSide appCardBorder(BuildContext context) => BorderSide(
  color: isDarkMode(context)
      ? const Color(0xFF2A3134)
      : const Color(0xFFE6E9E8),
  width: 1,
);

bool isRtlLayout(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl;

IconData directionalBackIcon(BuildContext context, {bool iosStyle = false}) {
  if (iosStyle) {
    return isRtlLayout(context)
        ? Icons.arrow_forward_ios
        : Icons.arrow_back_ios_new;
  }
  return isRtlLayout(context) ? Icons.arrow_forward : Icons.arrow_back;
}

IconData directionalChevronIcon(BuildContext context) =>
    isRtlLayout(context) ? Icons.chevron_left : Icons.chevron_right;

const authTextColor = Color(0xFF0E2E2B);
const authMutedColor = Color(0xFF8A9391);

/// Theme-aware orange: lighter in light mode, deeper in dark mode.
Color accentColor(BuildContext context) =>
    isDarkMode(context) ? const Color(0xFFD48300) : const Color(0xFFF5A00D);

InputDecoration authFieldDecoration(
  BuildContext context, {
  required String hint,
  required IconData icon,
  Widget? suffixIcon,
}) {
  final muted = mutedText(context);
  final accent = accentColor(context);
  final errorColor = Theme.of(context).colorScheme.error;
  const radius = BorderRadius.all(Radius.circular(appFieldRadius));
  const flatBorder = OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide.none,
  );
  return InputDecoration(
    hintText: tr(hint),
    hintStyle: TextStyle(color: muted),
    filled: true,
    fillColor: subtleFill(context),
    prefixIcon: Icon(icon, color: muted, size: 20),
    suffixIcon: suffixIcon,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    border: flatBorder,
    enabledBorder: flatBorder,
    focusedBorder: OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: accent, width: 1.3),
    ),
    errorBorder: flatBorder.copyWith(borderSide: BorderSide(color: errorColor)),
    focusedErrorBorder: flatBorder.copyWith(
      borderSide: BorderSide(color: errorColor, width: 1.4),
    ),
  );
}

Widget authBackButton(BuildContext context) {
  return Align(
    alignment: AlignmentDirectional.centerStart,
    child: Material(
      color: subtleFill(context),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => Navigator.of(context).maybePop(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            directionalBackIcon(context, iosStyle: true),
            textDirection: TextDirection.ltr,
            size: 16,
            color: primaryText(context),
          ),
        ),
      ),
    ),
  );
}

void showAuthSuccess(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF2E7D32),
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                tr(message),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
}

void showAuthError(BuildContext context, String message) {
  final translated = tr(message);
  ErrorNotifier.showAuthError(translated);
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDarkMode(context)
            ? const Color(0xFF8C1D18)
            : const Color(0xFFB3261E),
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                translated,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
}
