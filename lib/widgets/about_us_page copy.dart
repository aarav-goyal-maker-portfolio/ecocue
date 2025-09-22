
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
            'About Me',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Hi, I\'m Aarav Goyal, a high-school student who cares a lot about the planet.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'I built this app because I wanted a simple way to see my own carbon footprint and, more importantly, figure out how to reduce it. I\'m learning as I go, and I\'m turning that learning into a tool you can use every day.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'My Mission',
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
            'Why I Started This',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'I realized two things:\n\n'
            'Numbers cut the noise. When I see the impact of my choices, I make better ones.\n\n'
            'Small moves add up, especially when a lot of people make them together. This app is my way of helping that happen.',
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
            'Join Me / Contact Me',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Try integrating the app in your lifestyle for a while. Tell me what worked. Suggest a feature. If you find an error or have an idea, I want to hear it.',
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
                'EcoCue.app@gmail.com',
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