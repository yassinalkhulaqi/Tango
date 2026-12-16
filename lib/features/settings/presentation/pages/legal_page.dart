import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

class LegalSection {
  const LegalSection(this.title, this.body);

  final String title;
  final String body;
}

class LegalPage extends StatelessWidget {
  const LegalPage._({
    required this.heading,
    required this.updated,
    required this.sections,
  });

  factory LegalPage.privacy() => LegalPage._(
    heading: 'Privacy Policy',
    updated: 'Last updated: 2026-12-13',
    sections: const [
      LegalSection(
        'What we collect',
        'Account details (email, display name, optional avatar link and bio, locale), '
            'learning progress, quiz attempts, XP and streak history, the social content you '
            'create, notifications, and hashed session and reset tokens. We do not collect phone '
            'numbers, addresses, payment data, contacts, location or advertising identifiers.',
      ),
      LegalSection(
        'How we use it',
        'To run your account and learning experience, to secure the service (authentication, '
            'abuse prevention, rate limiting) and to compute your progress, rewards and '
            'leaderboards. No data is sold or shared for advertising.',
      ),
      LegalSection(
        'Security',
        'Passwords and refresh tokens are stored as bcrypt hashes, reset and recovery tokens are '
            'single-use and hashed, TOTP secrets are encrypted at rest, and production traffic is '
            'protected by TLS.',
      ),
      LegalSection(
        'Retention',
        'Account data is kept until you delete your account. Refresh tokens expire; reset tokens '
            'expire after 30 minutes. Operational server logs are kept for a limited period.',
      ),
      LegalSection(
        'Your rights',
        'You can access and correct your profile in the app, export all your data as JSON, and '
            'permanently delete your account from the Security centre. Deletion cascades to your '
            'learning and social data.',
      ),
      LegalSection(
        'Contact',
        'For privacy requests, contact the project maintainer through the repository.',
      ),
    ],
  );

  factory LegalPage.terms() => LegalPage._(
    heading: 'Terms of Service',
    updated: 'Last updated: 2026-12-13',
    sections: const [
      LegalSection(
        'Acceptance',
        'By creating an account or using CodeBro you agree to these terms. If you do not agree, '
            'do not use the service.',
      ),
      LegalSection(
        'Accounts',
        'You are responsible for your credentials and for activity under your account. Use a '
            'strong password and enable two-factor authentication. You must be old enough to '
            'consent to online services in your jurisdiction.',
      ),
      LegalSection(
        'Acceptable use',
        'Do not abuse, harass, impersonate, scrape at scale, attempt to break authentication or '
            'authorization controls, overload the service, or upload unlawful content. Security '
            'research must follow the responsible-disclosure policy in SECURITY.md.',
      ),
      LegalSection(
        'Your content',
        'You keep ownership of the posts, comments and code you submit. You grant the service the '
            'permission needed to store and display it to the audience you chose. Do not post '
            'content you have no right to share.',
      ),
      LegalSection(
        'Availability and changes',
        'The service is provided as-is while it evolves; features may change or be interrupted. '
            'Material changes to these terms are announced in the application or the repository.',
      ),
      LegalSection(
        'Termination',
        'You may delete your account at any time from the Security centre. Accounts that violate '
            'these terms may be suspended.',
      ),
      LegalSection(
        'Liability',
        'To the maximum extent permitted by law, the project is not liable for indirect damages '
            'or data loss. Keep your own backup of anything important you share.',
      ),
    ],
  );

  final String heading;
  final String updated;
  final List<LegalSection> sections;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(
          heading,
          style: AppTextStyles.titleLarge.copyWith(fontSize: 20),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          IconButton(
            tooltip: l10n.close,
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            Text(
              updated,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final section in sections) ...[
              Text(section.title, style: AppTextStyles.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                section.body,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ],
        ),
      ),
    );
  }
}
