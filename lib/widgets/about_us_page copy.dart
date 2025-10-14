import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_provider.dart';

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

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
          'About EcoCue',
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

            // Personal Introduction Section
            _buildPersonalSection(context),

            const SizedBox(height: 24),

            // Contact Section
            _buildContactSection(context),

            const SizedBox(height: 24),

            // Legal Notice & Copyright Section
            _buildLegalNoticeSection(context),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: context.signUpTextHeader.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.signUpTextHeader.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'About Us',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'We are Bytesphere Digital, a team that cares deeply about the planet and sustainable technology solutions.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'We built this app because we wanted a simple way to help people see their carbon footprint and, more importantly, figure out how to reduce it. We\'re constantly learning and improving, turning that knowledge into a tool you can use every day.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Our Mission',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Make climate action practical, personal, and possible.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              fontStyle: FontStyle.italic,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'If you can measure it, you can manage it.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              fontWeight: FontWeight.w500,
              decoration: TextDecoration.underline,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Why We Started This',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'We realized two things:\n\n'
            'Numbers cut the noise. When people see the impact of their choices, they make better ones.\n\n'
            'Small moves add up, especially when a lot of people make them together. This app is our way of helping that happen.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: context.signUpTextHeader.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.signUpTextHeader.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Join Us / Contact Us',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Try integrating the app in your lifestyle for a while. Tell us what worked. Suggest a feature. If you find an error or have an idea, we want to hear it.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.email_outlined,
                color: context.signUpTextHeader,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'contact@bytespheredigital.com',
                style: TextStyle(
                  color: context.signUpTextHeader,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegalNoticeSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: context.signUpTextHeader.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.signUpTextHeader.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Legal Notice & Copyright',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Eco Cue is an application managed by Bytesphere Digital.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'This application was created for testing and internal demonstration purposes only. Unauthorized access, usage, distribution, or exploitation of this application is strictly prohibited.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'By accessing or attempting to use this application, you acknowledge and agree to the following:',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          _buildLegalPoint(context, '1. Legal Terms', 
            'Any unauthorized attempt to use, copy, modify, reverse-engineer, or distribute this application or its content may result in legal action under applicable intellectual property and cybersecurity laws.'),
          const SizedBox(height: 12),
          _buildLegalPoint(context, '2. Ownership', 
            'All rights, including but not limited to source code, design assets, content, and intellectual property within this application, are the exclusive property of Bytesphere Digital.'),
          const SizedBox(height: 12),
          _buildLegalPoint(context, '3. Usage Restriction', 
            'This application is not intended for public release and may not function as expected for external users. Unauthorized usage is not permitted.'),
          const SizedBox(height: 12),
          _buildLegalPoint(context, '4. Contact', 
            'For permissions, business inquiries, or partnership opportunities, please contact us at the email above.'),
        ],
      ),
    );
  }

  Widget _buildLegalPoint(BuildContext context, String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: context.signUpTextHeader,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          content,
          style: TextStyle(
            color: context.signUpTextHeader,
            fontSize: 15,
            height: 1.5,
          ),
        ),
      ],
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
