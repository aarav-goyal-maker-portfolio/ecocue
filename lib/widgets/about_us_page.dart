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
          'EcoCue Guide: Climate & Footprint',
          style: TextStyle(
            color: context.signUpTextHeader,
            fontSize: 16,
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
