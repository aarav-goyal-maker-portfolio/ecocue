// import 'package:flutter/material.dart';
// import 'package:go_router/go_router.dart';
// import '../core/theme/app_theme.dart';
// import '../core/theme/theme_provider.dart';

// class AboutUsPage extends StatelessWidget {
//   const AboutUsPage({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: context.dashboardBackground,
//       appBar: AppBar(
//         backgroundColor: context.dashboardBackground,
//         elevation: 0,
//         leading: IconButton(
//           icon: Icon(Icons.arrow_back, color: context.signUpTextHeader),
//           onPressed: () => context.pop(),
//         ),
//         title: Text(
//           'EcoCue Guide: Climate & Footprint',
//           style: TextStyle(
//             color: context.signUpTextHeader,
//             fontSize: 16,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const SizedBox(height: 16),

//             _buildSection(
//               context,
//               '1) What is Global Warming?',
//               'Global warming is the long-term rise in Earth\'s average temperature caused by extra greenhouse gases (GHGs) like CO₂, methane (CH₄), and nitrous oxide (N₂O). These gases trap heat in the atmosphere, warming the air and oceans, melting ice, and shifting weather patterns.\n\n'
//                   'Key Facts:\n'
//                   '• 2023 was the hottest year on record, about 1.48°C above 1850–1900 levels\n'
//                   '• CO₂ concentration is ~425 ppm (mid-August 2025 weekly average at Mauna Loa), up from ~280 ppm pre-industrial\n'
//                   '• Sea level has risen ~10 cm since 1993, and the rise is accelerating',
//             ),

//             _buildSection(
//               context,
//               '2) What is a Carbon Footprint?',
//               'Your carbon footprint is the total GHGs you cause—directly and indirectly—from things like electricity, transport, food, and products. We report it in CO₂-equivalent (CO₂e) so different gases can be added together using their warming strength (GWP).\n\n'
//                   'Organizations often group emissions as:\n'
//                   '• Scope 1 (direct emissions)\n'
//                   '• Scope 2 (electricity)\n'
//                   '• Scope 3 (supply chain & use)',
//             ),

//             _buildSection(
//               context,
//               '3) Why Should We Reduce It?',
//               'Cutting emissions slows warming and reduces risks like extreme heat, flooding from sea-level rise, and crop losses.\n\n'
//                   'Health improves too: outdoor air pollution causes ~4.2 million premature deaths per year (fine particles from burning fuels are a major driver).',
//             ),

//             _buildSection(
//               context,
//               '4) What is CO₂e (CO₂-equivalent)?',
//               'Different gases trap different amounts of heat. CO₂e converts any gas into the amount of CO₂ with the same warming effect over a set time (usually 100 years).\n\n'
//                   'Current IPCC values widely used in reporting:\n'
//                   '• CH₄ ≈ 27–30× CO₂\n'
//                   '• N₂O ≈ 273× CO₂ (100-year)',
//             ),

//             _buildSection(
//               context,
//               '5) What Affects My Footprint the Most?',
//               'It varies by person, but the big pieces are usually:\n'
//                   '• Electricity & cooling (especially in hot climates)\n'
//                   '• Transport (car fuel and flights)\n'
//                   '• Food (especially high-emission meats)\n'
//                   '• Purchases (new stuff has an embedded footprint)\n\n'
//                   'Benchmarks (just for context): The global average is a bit under 5 t CO₂ per person. India is around ~2 t CO₂/person; the UAE is around ~20 t CO₂/person depending on the dataset and year. (Per-capita figures vary by method).',
//             ),

//             _buildSection(
//               context,
//               '6) Quick Wins You\'ll See in This App',
//               'Electricity: Use less and shift to cleaner power.\n\n'
//                   'Transport: Drive less, carpool, go EV where possible. Burning 1 L petrol ≈ 2.3 kg CO₂, so fuel saved = emissions avoided.\n\n'
//                   'Flights: Fewer flights, especially long-haul.\n\n'
//                   'Food: More plant-rich meals—lower footprint per calorie on average (Project Drawdown catalogs the evidence).\n\n'
//                   'Waste less & buy smart: Repair, reuse, and choose durable goods to cut "embedded" emissions.',
//             ),

//             _buildSection(
//               context,
//               '7) How the App Calculates',
//               'We use reputable emission factors (electricity, fuels, travel) and convert everything into kg or t CO₂e using IPCC GWPs. We cite sources alongside each factor so you can see the math.',
//             ),

//             _buildSection(
//               context,
//               '8) Frequently Asked Questions',
//               'Is offsetting enough? Offsets should be last, not first. Reduce what you can, then use high-quality credits only for what\'s left.\n\n'
//                   'Why do different sites show different numbers? Methods and data years differ (territorial vs. consumption-based, inclusion of non-CO₂ effects, etc.). We show our sources and assumptions so you can compare.\n\n'
//                   'What data do I need? Monthly electricity (kWh), distances by travel mode, flights per year, a rough food pattern, and spending habits. That\'s enough to get a solid estimate.',
//             ),

//             const SizedBox(height: 32),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildSection(BuildContext context, String title, String content) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 24.0),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             title,
//             style: TextStyle(
//               color: context.signUpTextHeader,
//               fontSize: 18,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           const SizedBox(height: 12),
//           Text(
//             content,
//             style: TextStyle(
//               color: context.signUpTextHeader,
//               fontSize: 16,
//               height: 1.5,
//               letterSpacing: 0.2,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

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
            
            // Educational Content
            // _buildSection(
            //   context,
            //   'What is Global Warming?',
            //   'Global warming is the long-term rise in Earth\'s average temperature caused by extra greenhouse gases (GHGs) like CO₂, methane (CH₄), and nitrous oxide (N₂O). These gases trap heat in the atmosphere, warming the air and oceans, melting ice, and shifting weather patterns.\n\n'
            //       'Key Facts:\n'
            //       '• 2023 was the hottest year on record, about 1.48°C above 1850–1900 levels\n'
            //       '• CO₂ concentration is ~425 ppm (mid-August 2025 weekly average at Mauna Loa), up from ~280 ppm pre-industrial\n'
            //       '• Sea level has risen ~10 cm since 1993, and the rise is accelerating',
            // ),

            // _buildSection(
            //   context,
            //   'What is a Carbon Footprint?',
            //   'Your carbon footprint is the total GHGs you cause—directly and indirectly—from things like electricity, transport, food, and products. We report it in CO₂-equivalent (CO₂e) so different gases can be added together using their warming strength (GWP).\n\n'
            //       'Organizations often group emissions as:\n'
            //       '• Scope 1 (direct emissions)\n'
            //       '• Scope 2 (electricity)\n'
            //       '• Scope 3 (supply chain & use)',
            // ),

            // _buildSection(
            //   context,
            //   'Why Should We Reduce It?',
            //   'Cutting emissions slows warming and reduces risks like extreme heat, flooding from sea-level rise, and crop losses.\n\n'
            //       'Health improves too: outdoor air pollution causes ~4.2 million premature deaths per year (fine particles from burning fuels are a major driver).',
            // ),

            // _buildSection(
            //   context,
            //   'What is CO₂e (CO₂-equivalent)?',
            //   'Different gases trap different amounts of heat. CO₂e converts any gas into the amount of CO₂ with the same warming effect over a set time (usually 100 years).\n\n'
            //       'Current IPCC values widely used in reporting:\n'
            //       '• CH₄ ≈ 27–30× CO₂\n'
            //       '• N₂O ≈ 273× CO₂ (100-year)',
            // ),

            // _buildSection(
            //   context,
            //   'What Affects My Footprint the Most?',
            //   'It varies by person, but the big pieces are usually:\n'
            //       '• Electricity & cooling (especially in hot climates)\n'
            //       '• Transport (car fuel and flights)\n'
            //       '• Food (especially high-emission meats)\n'
            //       '• Purchases (new stuff has an embedded footprint)\n\n'
            //       'Benchmarks (just for context): The global average is a bit under 5 t CO₂ per person. India is around ~2 t CO₂/person; the UAE is around ~20 t CO₂/person depending on the dataset and year.',
            // ),

            // _buildSection(
            //   context,
            //   'Quick Wins You\'ll See in This App',
            //   'Electricity: Use less and shift to cleaner power.\n\n'
            //       'Transport: Drive less, carpool, go EV where possible. Burning 1 L petrol ≈ 2.3 kg CO₂, so fuel saved = emissions avoided.\n\n'
            //       'Flights: Fewer flights, especially long-haul.\n\n'
            //       'Food: More plant-rich meals—lower footprint per calorie on average.\n\n'
            //       'Waste less & buy smart: Repair, reuse, and choose durable goods to cut "embedded" emissions.',
            // ),

            // _buildSection(
            //   context,
            //   'How the App Calculates',
            //   'We use reputable emission factors (electricity, fuels, travel) and convert everything into kg or t CO₂e using IPCC GWPs. We cite sources alongside each factor so you can see the math.',
            // ),

            // _buildSection(
            //   context,
            //   'What Makes EcoCue Different',
            //   'Student-built, action-first approach that puts you in control.\n\n'
            //       '• Local + global: Calculation factors match your country where possible; if data is missing, we use trusted global averages and tell you so.\n\n'
            //       '• Privacy-respecting: Your data is yours. It stays on your device. No selling personal data (ever).\n\n'
            //       '• Low-energy by design: Even the app tries to tread lightly with efficient code and minimal background processing.',
            // ),

            // _buildSection(
            //   context,
            //   'Frequently Asked Questions',
            //   'Is offsetting enough? Offsets should be last, not first. Reduce what you can, then use high-quality credits only for what\'s left.\n\n'
            //       'Why do different sites show different numbers? Methods and data years differ (territorial vs. consumption-based, inclusion of non-CO₂ effects, etc.). We show our sources and assumptions so you can compare.\n\n'
            //       'What data do I need? Monthly electricity (kWh), distances by travel mode, flights per year, a rough food pattern, and spending habits. That\'s enough to get a solid estimate.',
            // ),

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