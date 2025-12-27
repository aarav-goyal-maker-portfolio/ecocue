import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_provider.dart';

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentGreen = isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: CustomScrollView(
        slivers: [
          // Custom App Bar with gradient
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: context.dashboardBackground,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withAlpha(20) : Colors.black.withAlpha(15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: context.signUpTextHeader,
                  size: 20,
                ),
              ),
              onPressed: () => context.pop(),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accentGreen.withAlpha(isDark ? 60 : 40),
                      context.dashboardBackground,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    // Decorative circles
                    Positioned(
                      top: -50,
                      right: -30,
                      child: Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accentGreen.withAlpha(isDark ? 30 : 20),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 60,
                      right: 80,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accentGreen.withAlpha(isDark ? 40 : 25),
                        ),
                      ),
                    ),
                    // App branding
                    Positioned(
                      bottom: 40,
                      left: 24,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: accentGreen,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accentGreen.withAlpha(80),
                                      blurRadius: 20,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.eco_rounded,
                                  color: isDark ? Colors.black : Colors.white,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'EcoCue',
                                    style: TextStyle(
                                      color: context.signUpTextHeader,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'Lexend',
                                    ),
                                  ),
                                  Text(
                                    'Track. Reduce. Impact.',
                                    style: TextStyle(
                                      color: accentGreen,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: 'Lexend',
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Creator Card
                  _buildCreatorCard(context, isDark, accentGreen),

                  const SizedBox(height: 20),

                  // Mission Statement
                  _buildMissionCard(context, isDark, accentGreen),

                  const SizedBox(height: 20),

                  // Why I Started
                  _buildWhyCard(context, isDark, accentGreen),

                  const SizedBox(height: 20),

                  // Contact Section
                  _buildContactCard(context, isDark, accentGreen),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreatorCard(BuildContext context, bool isDark, Color accentGreen) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            isDark ? const Color(0xFF1A1A1A) : Colors.white,
            isDark ? const Color(0xFF151515) : const Color(0xFFFAFAFA),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(10),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withAlpha(8),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accentGreen, accentGreen.withAlpha(180)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    'AG',
                    style: TextStyle(
                      color: isDark ? Colors.black : Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Lexend',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aarav Goyal',
                      style: TextStyle(
                        color: context.signUpTextHeader,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Lexend',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: accentGreen.withAlpha(25),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Creator & Developer',
                        style: TextStyle(
                          color: accentGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Lexend',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Hi! I\'m a high-school student who cares a lot about the planet.',
            style: TextStyle(
              color: context.signUpTextHeader,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontFamily: 'Lexend',
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'I built this app because I wanted a simple way to see my own carbon footprint and, more importantly, figure out how to reduce it. I\'m learning as I go, and I\'m turning that learning into a tool you can use every day.',
            style: TextStyle(
              color: context.signUpTextHeader.withAlpha(180),
              fontSize: 15,
              fontFamily: 'Lexend',
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMissionCard(BuildContext context, bool isDark, Color accentGreen) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: accentGreen,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: accentGreen.withAlpha(60),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.flag_rounded,
                  color: isDark ? Colors.black : Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'My Mission',
                style: TextStyle(
                  color: isDark ? Colors.black : Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Lexend',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Make climate action practical, personal, and possible.',
            style: TextStyle(
              color: isDark ? Colors.black.withAlpha(230) : Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
              fontFamily: 'Lexend',
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '"If you can measure it, you can manage it."',
            style: TextStyle(
              color: isDark ? Colors.black.withAlpha(160) : Colors.white.withAlpha(200),
              fontSize: 14,
              fontWeight: FontWeight.w500,
              fontFamily: 'Lexend',
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhyCard(BuildContext context, bool isDark, Color accentGreen) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(10),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withAlpha(8),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentGreen.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.lightbulb_outline_rounded,
                  color: accentGreen,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Why I Started This',
                style: TextStyle(
                  color: context.signUpTextHeader,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Lexend',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildInsightRow(
            context,
            isDark,
            accentGreen,
            Icons.insights_rounded,
            'Numbers cut the noise',
            'When I see the impact of my choices, I make better ones.',
          ),
          const SizedBox(height: 16),
          _buildInsightRow(
            context,
            isDark,
            accentGreen,
            Icons.people_outline_rounded,
            'Small moves add up',
            'Especially when a lot of people make them together. This app is my way of helping that happen.',
          ),
        ],
      ),
    );
  }

  Widget _buildInsightRow(
    BuildContext context,
    bool isDark,
    Color accentGreen,
    IconData icon,
    String title,
    String description,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: accentGreen.withAlpha(15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: accentGreen,
            size: 18,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: context.signUpTextHeader,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Lexend',
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  color: context.signUpTextHeader.withAlpha(160),
                  fontSize: 14,
                  fontFamily: 'Lexend',
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContactCard(BuildContext context, bool isDark, Color accentGreen) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            isDark ? const Color(0xFF1A1A1A) : Colors.white,
            isDark ? const Color(0xFF151515) : const Color(0xFFFAFAFA),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentGreen.withAlpha(40),
          width: 1.5,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withAlpha(8),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentGreen.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: accentGreen,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Get In Touch',
                style: TextStyle(
                  color: context.signUpTextHeader,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Lexend',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Try integrating the app in your lifestyle for a while. Tell me what worked. Suggest a feature. If you find an error or have an idea, I want to hear it.',
            style: TextStyle(
              color: context.signUpTextHeader.withAlpha(180),
              fontSize: 15,
              fontFamily: 'Lexend',
              height: 1.6,
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () async {
              final uri = Uri.parse('mailto:ecocue.app@gmail.com');
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri);
              }
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: accentGreen.withAlpha(15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accentGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.email_rounded,
                      color: isDark ? Colors.black : Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Email',
                          style: TextStyle(
                            color: context.signUpTextHeader.withAlpha(140),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Lexend',
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'EcoCue.app@gmail.com',
                          style: TextStyle(
                            color: context.signUpTextHeader,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Lexend',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: accentGreen,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
