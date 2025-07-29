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
          icon: Icon(
            Icons.arrow_back,
            color: context.signUpTextHeader,
          ),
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
            Text(
              'Last Updated: July 26, 2024',
              style: TextStyle(
                color: context.signUpTextHeader,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 32),
            
            _buildSection(
              context,
              'Acceptance of Terms',
              'By accessing or using the EcoWell app, you agree to be bound by these Terms and Conditions. If you do not agree to these terms, please do not use the app.',
            ),
            
            _buildSection(
              context,
              'Use of the App',
              'The EcoWell app is intended for personal, non-commercial use. You may not use the app for any illegal or unauthorized purpose. You must comply with all applicable laws and regulations.',
            ),
            
            _buildSection(
              context,
              'User Conduct',
              'You are responsible for your conduct while using the app. You agree not to engage in any activity that interferes with or disrupts the app or its services. You may not use the app to transmit any harmful or offensive content.',
            ),
            
            _buildSection(
              context,
              'Intellectual Property',
              'All content and materials available on the EcoWell app, including but not limited to text, graphics, logos, and software, are the property of EcoWell or its licensors and are protected by copyright and other intellectual property laws.',
            ),
            
            _buildSection(
              context,
              'Disclaimers',
              'The EcoWell app is provided "as is" without any warranties, express or implied. We do not guarantee the accuracy, completeness, or reliability of the app\'s content or services.',
            ),
            
            _buildSection(
              context,
              'Limitation of Liability',
              'In no event shall EcoWell be liable for any direct, indirect, incidental, special, or consequential damages arising out of or in connection with your use of the app.',
            ),
            
            _buildSection(
              context,
              'Governing Law',
              'These Terms and Conditions shall be governed by and construed in accordance with the laws of the jurisdiction in which EcoWell is located, without regard to its conflict of law principles.',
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