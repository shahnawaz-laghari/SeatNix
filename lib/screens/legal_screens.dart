import 'package:flutter/material.dart' hide Text;

import '../widgets/auth_style.dart';
import '../widgets/localized_text.dart';
import 'customer_service_screen.dart';

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({
    super.key,
    required this.titleKey,
    required this.sections,
  });

  final String titleKey;
  final List<({String titleKey, String bodyKey})> sections;

  bool get _isPrivacy => titleKey == 'Privacy policy';

  IconData get _documentIcon =>
      _isPrivacy ? Icons.privacy_tip_outlined : Icons.gavel_outlined;

  String get _eyebrow => _isPrivacy ? 'PRIVACY & DATA' : 'TERMS OF USE';

  String get _summary => _isPrivacy
      ? 'How SeatNix handles your account, booking and payment information.'
      : 'The rules that apply when you use SeatNix to plan and book trips.';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: screenBackground(context),
      appBar: AppBar(
        backgroundColor: screenBackground(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            directionalBackIcon(context),
            textDirection: TextDirection.ltr,
            color: primaryText(context),
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          titleKey,
          style: TextStyle(
            color: primaryText(context),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _DocumentHeader(
            icon: _documentIcon,
            eyebrow: _eyebrow,
            titleKey: titleKey,
            summary: _summary,
            sectionCount: sections.length,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 15,
                  decoration: BoxDecoration(
                    color: accentColor(context),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'In this document',
                  style: TextStyle(
                    color: accentColor(context),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < sections.length; i++)
            _SectionCard(
              number: i + 1,
              titleKey: sections[i].titleKey,
              bodyKey: sections[i].bodyKey,
            ),
          const SizedBox(height: 8),
          const _SupportFooter(),
        ],
      ),
    );
  }
}

class _DocumentHeader extends StatelessWidget {
  const _DocumentHeader({
    required this.icon,
    required this.eyebrow,
    required this.titleKey,
    required this.summary,
    required this.sectionCount,
  });

  final IconData icon;
  final String eyebrow;
  final String titleKey;
  final String summary;
  final int sectionCount;

  @override
  Widget build(BuildContext context) {
    final tint = accentColor(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBackground(context),
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.fromBorderSide(appCardBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: tint, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: TextStyle(
                        color: tint,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      titleKey,
                      style: TextStyle(
                        color: primaryText(context),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            summary,
            textAlign: TextAlign.start,
            style: TextStyle(
              color: mutedText(context),
              fontSize: 13.5,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: dividerColor(context)),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.schedule_outlined,
                size: 14,
                color: mutedText(context),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr('Last updated: {date}', {'date': 'Nov 2026'}),
                  style: TextStyle(color: mutedText(context), fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: subtleFill(context),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  tr('{count} sections', {'count': '$sectionCount'}),
                  style: TextStyle(
                    color: primaryText(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.number,
    required this.titleKey,
    required this.bodyKey,
  });

  final int number;
  final String titleKey;
  final String bodyKey;

  @override
  Widget build(BuildContext context) {
    final tint = accentColor(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBackground(context),
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.fromBorderSide(appCardBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  number.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: tint,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  titleKey,
                  style: TextStyle(
                    color: primaryText(context),
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: dividerColor(context)),
          const SizedBox(height: 12),
          Text(
            bodyKey,
            textAlign: TextAlign.start,
            softWrap: true,
            style: TextStyle(
              color: mutedText(context),
              fontSize: 14,
              height: 1.65,
            ),
          ),
        ],
      ),
    );
  }
}

class _SupportFooter extends StatelessWidget {
  const _SupportFooter();

  @override
  Widget build(BuildContext context) {
    final tint = accentColor(context);
    return Container(
      decoration: BoxDecoration(
        color: cardBackground(context),
        borderRadius: BorderRadius.circular(appCardRadius),
        border: Border.fromBorderSide(appCardBorder(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CustomerServiceScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.support_agent_rounded, color: tint, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Need help?',
                      style: TextStyle(
                        color: primaryText(context),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Our support team is here for you.',
                      style: TextStyle(
                        color: mutedText(context),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                directionalChevronIcon(context),
                textDirection: TextDirection.ltr,
                color: mutedText(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const privacyPolicySections = <({String titleKey, String bodyKey})>[
  (
    titleKey: 'Information we collect',
    bodyKey: 'We collect the name, email address and phone number you provide when you create an account, plus the travel routes, seats and payment summaries associated with your bookings.',
  ),
  (
    titleKey: 'How we use your information',
    bodyKey: 'Your information is used to create and manage your account, show your travel and payment history, and send important service messages such as booking confirmations.',
  ),
  (
    titleKey: 'Payment information',
    bodyKey: 'During testing, payments are simulated. We never store your full card number or security code. Only the cardholder name, expiry date and last four digits are saved for display.',
  ),
  (
    titleKey: 'Data storage',
    bodyKey: 'Account data is stored by our authentication provider. Travel and payment summaries are also cached on your device so you can view them offline.',
  ),
  (
    titleKey: 'Your choices',
    bodyKey: 'You can delete saved trips from Travel History at any time, and you can control notification and visibility preferences in Settings.',
  ),
];

const termsSections = <({String titleKey, String bodyKey})>[
  (
    titleKey: 'Using SeatNix',
    bodyKey: 'SeatNix helps you find routes, choose seats and keep a record of your trips. You must provide accurate account information and keep your password secure.',
  ),
  (
    titleKey: 'Bookings and payments',
    bodyKey: 'The payment flow in this version is a demonstration. No real money is charged and no real ticket is issued. Live payments will be introduced in a future release.',
  ),
  (
    titleKey: 'Seat availability',
    bodyKey: 'Seat information shown in the app is sample data. Always confirm your seat and travel details with the operator before departure.',
  ),
  (
    titleKey: 'Acceptable use',
    bodyKey: 'Do not attempt to interfere with the app, access other accounts, or use the service for unlawful purposes.',
  ),
  (
    titleKey: 'Changes to these terms',
    bodyKey: 'These terms may be updated as the app develops. Continued use of SeatNix after an update means you accept the revised terms.',
  ),
];
