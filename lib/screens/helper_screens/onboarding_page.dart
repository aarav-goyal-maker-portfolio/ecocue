import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      context.push('/signup');
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/info_onboarding.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  children: const [
                    OnboardingPage1(),
                    OnboardingPage2(),
                    OnboardingPage3(),
                  ],
                ),
              ),
              _buildBottomNavigation(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.of(context).size.width * 0.06,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Previous Button
              GestureDetector(
                onTap: _currentPage > 0 ? _previousPage : null,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: MediaQuery.of(context).size.width * 0.06,
                    vertical: MediaQuery.of(context).size.height * 0.015,
                  ),
                  decoration: BoxDecoration(
                    color: _currentPage > 0
                        ? const Color(0xFF808080)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: _currentPage > 0
                        ? [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.arrow_back,
                        color: _currentPage > 0
                            ? Colors.white
                            : Colors.transparent,
                        size: MediaQuery.of(context).size.width * 0.05,
                      ),
                      SizedBox(width: MediaQuery.of(context).size.width * 0.02),
                      Text(
                        'Previous',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: MediaQuery.of(context).size.width * 0.04,
                          color: _currentPage > 0
                              ? Colors.white
                              : Colors.transparent,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Next Button
              GestureDetector(
                onTap: _nextPage,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: MediaQuery.of(context).size.width * 0.06,
                    vertical: MediaQuery.of(context).size.height * 0.015,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF808080),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Text(
                        _currentPage == 2 ? 'Get Started' : 'Next',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: MediaQuery.of(context).size.width * 0.04,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: MediaQuery.of(context).size.width * 0.02),
                      Icon(
                        Icons.arrow_forward,
                        color: Colors.white,
                        size: MediaQuery.of(context).size.width * 0.05,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
          _buildPageIndicator(),
        ],
      ),
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        3,
        (index) => Container(
          margin: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width * 0.01,
            vertical: MediaQuery.of(context).size.width * 0.06,
          ),
          width: _currentPage == index
              ? MediaQuery.of(context).size.width * 0.08
              : MediaQuery.of(context).size.width * 0.02,
          height: MediaQuery.of(context).size.height * 0.008,
          decoration: BoxDecoration(
            color: _currentPage == index
                ? const Color(0xFF1AE51A) // Filled color
                : const Color(0xFFD1E8D1), // Unfilled color
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}

// Page 1: Global Warming Stats
class OnboardingPage1 extends StatelessWidget {
  const OnboardingPage1({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.of(context).size.width * 0.06,
        vertical: MediaQuery.of(context).size.height * 0.03,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitle(context, "Global warming isn't distant – it's daily"),
          SizedBox(height: MediaQuery.of(context).size.height * 0.04),
          _buildStatsCards(context),
          SizedBox(height: MediaQuery.of(context).size.height * 0.04),
          _buildImpactSection(context),
          SizedBox(height: MediaQuery.of(context).size.height * 0.04),
          _buildCollectiveImpact(context),
        ],
      ),
    );
  }

  Widget _buildTitle(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: 'Lexend',
        fontSize: MediaQuery.of(context).size.width * 0.07,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }

  Widget _buildStatsCards(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            context,
            'Warming so far',
            '≈ 1.1°C',
          ),
        ),
        SizedBox(width: MediaQuery.of(context).size.width * 0.04),
        Expanded(
          child: _buildStatCard(
            context,
            'CO₂/year',
            '36+ Gt',
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value) {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.05),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD1E8D1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: MediaQuery.of(context).size.width * 0.035,
              color: Colors.white,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.01),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: MediaQuery.of(context).size.width * 0.08,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImpactSection(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.05),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD1E8D1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressBar(context, 'Power/Heat', 0.70),
          SizedBox(height: MediaQuery.of(context).size.height * 0.025),
          _buildProgressBar(context, 'Food', 0.40),
          SizedBox(height: MediaQuery.of(context).size.height * 0.025),
          _buildProgressBar(context, 'Transport', 0.60),
        ],
      ),
    );
  }

  Widget _buildProgressBar(BuildContext context, String label, double value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: MediaQuery.of(context).size.width * 0.045,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            Text(
              '${(value * 100).toInt()}%',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: MediaQuery.of(context).size.width * 0.04,
                color: Colors.white,
              ),
            ),
          ],
        ),
        SizedBox(height: MediaQuery.of(context).size.height * 0.01),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value,
            backgroundColor: const Color(0xFFD1E8D1), // Unfilled
            valueColor: const AlwaysStoppedAnimation<Color>(
              Color(0xFF1AE51A), // Filled
            ),
            minHeight: MediaQuery.of(context).size.height * 0.012,
          ),
        ),
      ],
    );
  }

  Widget _buildCollectiveImpact(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.05),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD1E8D1),
          width: 1,
        ),
      ),
      child: Text(
        '1M people × 1 kg/day = 365000 t CO2e/Year Avoided',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: MediaQuery.of(context).size.width * 0.04,
          color: Colors.white,
          height: 1.5,
        ),
      ),
    );
  }
}

// Page 2: What is Carbon Footprint
class OnboardingPage2 extends StatelessWidget {
  const OnboardingPage2({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.of(context).size.width * 0.06,
        vertical: MediaQuery.of(context).size.height * 0.03,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitle(context, 'What is a Carbon Footprint?'),
          SizedBox(height: MediaQuery.of(context).size.height * 0.04),
          _buildDefinitionCard(context),
          SizedBox(height: MediaQuery.of(context).size.height * 0.04),
          _buildCalculationCard(context),
        ],
      ),
    );
  }

  Widget _buildTitle(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: 'Lexend',
        fontSize: MediaQuery.of(context).size.width * 0.07,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }

  Widget _buildDefinitionCard(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.05),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD1E8D1),
          width: 1,
        ),
      ),
      child: RichText(
        text: TextSpan(
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: MediaQuery.of(context).size.width * 0.04,
            color: Colors.white,
            height: 1.6,
          ),
          children: [
            const TextSpan(
              text:
                  'Your carbon footprint is the total amount of greenhouse gases (GHGs) – mainly carbon dioxide (CO₂), methane (CH₄), nitrous oxide (N₂O) – that are released into the atmosphere as a result of your daily activities.\n\n',
            ),
            const TextSpan(
              text: 'It\'s measured in kilograms or tonnes of ',
            ),
            TextSpan(
              text: 'CO₂ equivalent (CO₂e)',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const TextSpan(text: '.'),
          ],
        ),
      ),
    );
  }

  Widget _buildCalculationCard(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.05),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD1E8D1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How Carbon Footprint is Calculated',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: MediaQuery.of(context).size.width * 0.045,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.015),
          Text(
            'Calculation depends on:',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: MediaQuery.of(context).size.width * 0.04,
              color: Colors.white,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.015),
          ...[
            'Energy used (kWh)',
            'Fuel consumption (liters)',
            'Distance traveled (km)',
            'Type of diet and food consumption',
            'Goods and services purchased',
          ].map((item) => Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).size.height * 0.01,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '• ',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: MediaQuery.of(context).size.width * 0.04,
                        color: Colors.white,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: MediaQuery.of(context).size.width * 0.04,
                          color: Colors.white,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

// Page 3: EcoCue Features
class OnboardingPage3 extends StatelessWidget {
  const OnboardingPage3({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.of(context).size.width * 0.06,
        vertical: MediaQuery.of(context).size.height * 0.03,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitle(context, 'EcoCue – Where Wellness Meets the Planet'),
          SizedBox(height: MediaQuery.of(context).size.height * 0.04),
          _buildFeaturesCard(context),
          SizedBox(height: MediaQuery.of(context).size.height * 0.04),
          _buildAiTipsCard(context),
        ],
      ),
    );
  }

  Widget _buildTitle(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: 'Lexend',
        fontSize: MediaQuery.of(context).size.width * 0.07,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }

  Widget _buildFeaturesCard(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.05),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD1E8D1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFeatureItem(
            context,
            '🌍',
            'Track your carbon footprint with every step, meal, and habit.',
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
          _buildFeatureItem(
            context,
            '💧',
            'Stay healthy and hydrated while living sustainably.',
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
          _buildFeatureItem(
            context,
            '⚡',
            'Get smart eco-tips powered by AI to cut your daily emissions.',
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
          _buildFeatureItem(
            context,
            '🌱',
            'Join a community that turns small actions into global impact.',
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
          _buildFeatureItem(
            context,
            '🏋️',
            'Live better, feel lighter, and make the Earth breathe easier.',
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(BuildContext context, String emoji, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          emoji,
          style: TextStyle(
            fontSize: MediaQuery.of(context).size.width * 0.06,
          ),
        ),
        SizedBox(width: MediaQuery.of(context).size.width * 0.03),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: MediaQuery.of(context).size.width * 0.04,
              color: Colors.white,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAiTipsCard(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.05),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD1E8D1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AI-Based Eco Suggestions',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: MediaQuery.of(context).size.width * 0.045,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.015),
          Text(
            'The app doesn\'t just show numbers – it coaches users to do better.',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: MediaQuery.of(context).size.width * 0.04,
              color: Colors.white,
              height: 1.5,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
          _buildTipExample(
            context,
            '"Take public transport twice this week – you\'ll save 5 kg CO₂."',
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.015),
          _buildTipExample(
            context,
            '"Switch to 3 plant-based meals – that\'s 1.2 kg CO₂ saved."',
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.015),
          _buildTipExample(
            context,
            '"Unplug idle electronics – reduce 10% power use."',
          ),
        ],
      ),
    );
  }

  Widget _buildTipExample(BuildContext context, String tip) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '• ',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: MediaQuery.of(context).size.width * 0.04,
            color: Colors.white,
          ),
        ),
        Expanded(
          child: Text(
            tip,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: MediaQuery.of(context).size.width * 0.035,
              color: Colors.white,
              fontStyle: FontStyle.italic,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
