import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_provider.dart';

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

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
          'Terms and Conditions',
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
              '1) Who can use the App',
              'You must be the minimum age in your country required to use the app. If you are under the required age, you need a parent/guardian’s permission.\n'
                  'You confirm you have the legal right to use the App in your country.',
            ),

            _buildSection(
              context,
              '2) What the App does (and doesn’t do)',
              'The App estimates carbon emissions (CO₂e) from inputs you provide (e.g., electricity, travel, food etc).\n\n'
                  'Estimates only: Results depend on data you enter and on emission factors that change over time. We do not guarantee accuracy or completeness. We have used free to use, widely available emission factors. We have used emission factors “as is” available. We are not liable for any errors arising from inaccuracy of emission factors or calculations per se.\n\n'
                  'No professional advice: The App is for education and guidance, not legal, financial, engineering, or medical advice. This app is not to be used for professional / business carbon footprint calculations. Not for industrial use or for profit purposes.',
            ),

            _buildSection(
              context,
              '3) Your account & security',
              'You are responsible for the security of your device, login, and any data you submit.\n'
                  'If you suspect unauthorized use, change your password.',
            ),

            _buildSection(
              context,
              '4) Privacy',
              'Your privacy matters. Our Privacy Policy explains what we collect, why, and how we protect it.\n'
                  'By using the App, you consent to our data practices described in the Privacy Policy, including storage/processing by trusted providers in other countries when necessary.',
            ),

            _buildSection(
              context,
              '5) User content & feedback',
              'You grant us a worldwide, non-exclusive, royalty-free license to use your content as needed to operate and improve the App.\n'
                  'If you send feedback or ideas, you agree we may use them without obligation (e.g., no payment or attribution required).',
            ),

            _buildSection(
              context,
              '6) Acceptable use',
              'You agree not to:\n'
                  'Break the law, violate others’ rights, or misuse the App.\n'
                  'Attempt to copy, reverse-engineer, or interfere with the App’s operation or security.\n'
                  'Upload harmful code or use bots/scrapers without written permission.\n'
                  'Misrepresent data or attempt to manipulate our services.',
            ),

            _buildSection(
              context,
              '7) App license & intellectual property',
              'We grant you a limited, personal, non-transferable, revocable license to use the App according to these Terms.\n'
                  'The App (code, design, logos, text) is our property or our licensors’, protected by IP laws.\n'
                  'You may not use our name, logo, or marks without written permission, except for normal use of the App.',
            ),

            _buildSection(
              context,
              '8) Third-party services & links',
              'The App may link to other websites, datasets, maps, app stores, or payment providers. We don’t control them and aren’t responsible for their content or policies.\n'
                  'Some features may rely on third-party emission factors or open-source components.',
            ),

            _buildSection(
              context,
              '9) Emission factors, methods & changes',
              'Emission factors may change periodically (e.g., electricity grid factors, transport multipliers). Though we will try to keep the app uptodate, we are not obliged to update the factors as new factors become available. The updates may be delayed.\n'
                  'Updates can change your results over time even if your inputs don’t change. We’ll try to note major methodology changes in-app.',
            ),

            _buildSection(
              context,
              '10) Disclaimers',
              '“As is”: The App is provided as is and as available. We disclaim all warranties to the fullest extent permitted by law (including fitness for a particular purpose and non-infringement).\n'
                  'We do not promise uninterrupted or error-free operation. The app may cease to function any time without notice. We do not guarantee retention of your past data or maintainance of your records.',
            ),

            _buildSection(
              context,
              '11) Limitation of liability',
              'To the maximum extent permitted by law, we are not liable for indirect, incidental, special, consequential, or punitive damages, or for loss of data, profits, revenues, or business, arising from your use of (or inability to use) the App.\n'
                  'Our total liability for any claim is limited to the amount you paid us for the App in the 12 months before the claim.',
            ),

            _buildSection(
              context,
              '12) Indemnity',
              'You agree to indemnify, defend, and hold harmless EcoCue and its affiliates, officers, employees, and agents from all claims, damages, liabilities, and costs (including reasonable attorneys’ fees) arising from your use of the App, your content, or your breach of these Terms/law.',
            ),

            _buildSection(
              context,
              '13) Suspension & termination',
              'We may suspend or end access if you violate these Terms, pose a security risk, or misuse the App.\n'
                  'We may suspend or end your access to the app without proving any reason.',
            ),

            _buildSection(
              context,
              '14) Governing law & disputes',
              'These Terms are governed by the laws of India, without regard to conflict-of-law rules.\n'
                  'If you are a consumer your rights are limited by this section.',
            ),

            _buildSection(
              context,
              '15) Changes to these Terms',
              'We may update these Terms from time to time. If you continue using the App after changes take effect, you accept the updated Terms.',
            ),

            _buildSection(
              context,
              '16) Community & User Contributions',
              'Public nature: Community posts and comments may be public and viewable by others. Do not share confidential information, personal data of others, or anything you are not comfortable making public.\n\n'
                  'Content standards: You agree not to post content that is: illegal; infringing (copyright, trademark, patent, publicity, or privacy); false or misleading; hateful, harassing, bullying, threatening, or inciting violence; sexually explicit or exploitative; self-harm or suicide content; doxxing or other unlawful disclosure of personal data; malware or harmful code; spam, scams, unauthorized ads, or solicitations; or that encourages dangerous or unlawful activities.\n\n'
                  'Your rights & license to us: You retain ownership of your posts. By submitting community content, you grant EcoCue a worldwide, non-exclusive, royalty-free, transferable, and sublicensable license to host, store, reproduce, adapt (for formatting/display), publish, translate, distribute, and display that content solely to operate, promote, and improve the App and the community features. You also grant other users a limited license to view and share your content through the App’s normal functionality.\n\n'
                  'Your promises: You represent that you have all rights needed to post the content and that it does not violate law or third-party rights. You are solely responsible for your posts and for your interactions with other users.\n\n'
                  'Moderation & enforcement: We may (but are not obligated to) pre- or post-moderate, remove, disable, or refuse any content; limit community features; or suspend/terminate accounts at our discretion for any reason (including violations of these Terms or risk to users/systems). We may preserve content and disclose information if required by law or to protect users, our Services, or the public. We operate a repeat-infringer policy for intellectual-property violations.\n\n'
                  'Non-commercial use: Community spaces are for personal, non-commercial use unless we give written permission. No ads, promotions, fundraising, or market research/surveys without approval.\n\n'
                  'Safety: Use caution when interacting with others online or offline. We are not responsible for user conduct. Do not arrange in-person meetings with strangers through the App; if you do, you do so at your own risk.\n\n'
                  'Data retention & removal: Community content may be copied, cached, or backed up. If you delete a post, we are not required to remove prior copies, quotes, or backups; removal may not be immediate.',
            ),

            _buildSection(
              context,
              '17) Contact',
              'Questions about these Terms or your account?\nEmail: EcoCue.app@gmail.com',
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
