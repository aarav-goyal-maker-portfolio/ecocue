import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_provider.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.signUpTextHeader),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Privacy Policy',
          style: TextStyle(
            color: context.signUpTextHeader,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),

            _buildSection(
              context,
              '1) Who we are',
              'Controller/Operator: Bytesphere Digital\nContact: contact@bytespheredigital.com',
            ),

            _buildSection(
              context,
              '2) Scope',
              'This policy covers the EcoCue mobile app and any companion sites/services we operate (together, the "Services"). It does not cover third-party websites or services we link to.',
            ),

            _buildSection(
              context,
              '3) What we collect',
              'We collect the minimum data needed to run the app and improve it. Some data stays only on your device unless you choose to sync or share.\n\n'
                  'A. Data you provide\n'
                  'Account details (if you sign up): name/alias, email, password (hashed).\n'
                  'Footprint inputs: electricity (kWh), fuel/transport, flights, food pattern, notes, goals, and preferences.\n'
                  'Feedback/support messages.\n\n'
                  'B. Data collected automatically\n'
                  'App diagnostics/usage (optional): crash logs, performance events, feature usage counts.\n'
                  'Device basics: app version, OS version, language, time zone.\n'
                  'Approximate location (only if you enable features like country-specific factors). We do not collect precise GPS by default.\n\n'
                  'C. Payments (if applicable)\n'
                  'For premium features, purchases are processed by Apple App Store or Google Play. We receive transaction confirmations but no full payment card data.\n\n'
                  'D. Cookies/local storage\n'
                  'In the app we use local storage to save your settings. On our website we may use cookies for basic analytics and session management.',
            ),

            _buildSection(
              context,
              '4) Why we collect it (purposes)',
              'Core functionality: calculate and display your estimated emissions (CO₂e), save history, and show tips/action cards.\n'
                  'Sync/backup (optional): if you enable cloud sync, we store your inputs securely so you can access them across devices.\n'
                  'Support & safety: respond to requests, fix bugs, detect abuse or service misuse.\n'
                  'Improvement & stats: aggregate/anonymous analytics to understand which features help most and to improve emission factors and UX.\n'
                  'Legal/compliance: meet our legal obligations and enforce our Terms.',
            ),

            _buildSection(
              context,
              '5) Legal bases (for users in EEA/UK and similar jurisdictions)',
              'Performance of a contract: to provide the Services you request.\n'
                  'Legitimate interests: to secure, maintain, and improve the Services (balanced against your rights).\n'
                  'Consent: for things like optional analytics, notifications, or location-based features. You can withdraw consent in Settings at any time.\n'
                  'Legal obligation: where laws require us to keep certain records.',
            ),

            _buildSection(
              context,
              '6) How we share data',
              'We do not sell your personal data. We share data only with:\n'
                  'Service providers ("processors") who help us operate the Services (e.g., cloud hosting, crash analytics, email). They must follow our instructions and protect your data.\n'
                  'Legal/disclosure if required by law, valid legal process, or to protect our users and Services.\n'
                  'With your direction (e.g., if you connect a third-party account or export data).\n'
                  'Common processors we may use: cloud hosting (e.g., AWS/Google Cloud), analytics/crash reporting (e.g., Firebase Crashlytics/Sentry).',
            ),

            _buildSection(
              context,
              '7) International transfers',
              'We may process/store data in countries other than where you live. Where required, we use safeguards such as Standard Contractual Clauses (SCCs) or equivalent mechanisms.',
            ),

            _buildSection(
              context,
              '8) Data retention',
              'Account & footprint data: usually kept until you delete it or close your account. We do not guarantee to retain your data. The data may be deleted at any time without any notice.\n'
                  'Support emails/requests: varies.\n'
                  'Crash/analytics (if enabled): typically 12–18 months in aggregate form.\n'
                  'Backups: encrypted and cycled. We may keep limited data as necessary to meet legal obligations or resolve disputes.',
            ),

            _buildSection(
              context,
              '9) Security',
              'We use reasonable technical and organizational measures, including encryption in transit and at rest, access controls, and data minimization. No system is 100% secure; please keep your device and account credentials safe.',
            ),

            _buildSection(
              context,
              '10) Your choices & controls',
              'No account mode: you can use many features without creating an account.\n'
                  'On-device by default: your footprint inputs stay on your device unless you turn on sync.\n'
                  'Export: you can export your data as CSV/JSON in Settings → Data (if we provide the feature in your region/app version).\n'
                  'Delete: delete entries in app.\n'
                  'Permissions: you can disable location/notifications/analytics at any time in Settings.',
            ),

            _buildSection(
              context,
              '11) Your privacy rights',
              'Your rights depend on where you live. Subject to local law, you may have the right to access, correct, delete, restrict, object, port, or withdraw consent.',
            ),

            _buildSection(
              context,
              '12) Children\'s privacy',
              'The Services are for users age higher than the minimum age in their country. We do not knowingly collect personal data from children under that age. If you believe a child has provided personal data, the responsibility of deleting it lies with you.\n'
                  'School/club use: If used in a supervised setting, the organizer is responsible for obtaining any required consents.',
            ),

            _buildSection(
              context,
              '13) Third-party links & content',
              'We may link to external resources (e.g., government emission factors, NGO guides). We are not responsible for their privacy practices. Review their policies before sharing information.',
            ),
            _buildSection(
              context,
              '14) Changes to this policy',
              'We may update this policy from time to time. We\'ll post the new version in-app and update the Effective date.',
            ),

            _buildSection(
              context,
              '15) Contact us',
              'Questions or requests about privacy?\nEmail: contact@bytespheredigital.com',
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              height: 1.5,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}