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
              '1) What is Global Warming?',
              'Global warming is the long-term rise in Earth\'s average temperature caused by extra greenhouse gases (GHGs) like CO₂, methane (CH₄), and nitrous oxide (N₂O). These gases trap heat in the atmosphere, warming the air and oceans, melting ice, and shifting weather patterns.\n\n'
                  'Key Facts:\n'
                  '• 2023 was the hottest year on record, about 1.48°C above 1850–1900 levels\n'
                  '• CO₂ concentration is ~425 ppm (mid-August 2025 weekly average at Mauna Loa), up from ~280 ppm pre-industrial\n'
                  '• Sea level has risen ~10 cm since 1993, and the rise is accelerating',
            ),

            _buildSection(
              context,
              '2) What is a Carbon Footprint?',
              'Your carbon footprint is the total GHGs you cause—directly and indirectly—from things like electricity, transport, food, and products. We report it in CO₂-equivalent (CO₂e) so different gases can be added together using their warming strength (GWP).\n\n'
                  'Organizations often group emissions as:\n'
                  '• Scope 1 (direct emissions)\n'
                  '• Scope 2 (electricity)\n'
                  '• Scope 3 (supply chain & use)',
            ),

            _buildSection(
              context,
              '3) Why Should We Reduce It?',
              'Cutting emissions slows warming and reduces risks like extreme heat, flooding from sea-level rise, and crop losses.\n\n'
                  'Health improves too: outdoor air pollution causes ~4.2 million premature deaths per year (fine particles from burning fuels are a major driver).',
            ),

            _buildSection(
              context,
              '4) What is CO₂e (CO₂-equivalent)?',
              'Different gases trap different amounts of heat. CO₂e converts any gas into the amount of CO₂ with the same warming effect over a set time (usually 100 years).\n\n'
                  'Current IPCC values widely used in reporting:\n'
                  '• CH₄ ≈ 27–30× CO₂\n'
                  '• N₂O ≈ 273× CO₂ (100-year)',
            ),

            _buildSection(
              context,
              '5) What Affects My Footprint the Most?',
              'It varies by person, but the big pieces are usually:\n'
                  '• Electricity & cooling (especially in hot climates)\n'
                  '• Transport (car fuel and flights)\n'
                  '• Food (especially high-emission meats)\n'
                  '• Purchases (new stuff has an embedded footprint)\n\n'
                  'Benchmarks (just for context): The global average is a bit under 5 t CO₂ per person. India is around ~2 t CO₂/person; the UAE is around ~20 t CO₂/person depending on the dataset and year. (Per-capita figures vary by method).',
            ),

            _buildSection(
              context,
              '6) Quick Wins You\'ll See in This App',
              'Electricity: Use less and shift to cleaner power.\n\n'
                  'Transport: Drive less, carpool, go EV where possible. Burning 1 L petrol ≈ 2.3 kg CO₂, so fuel saved = emissions avoided.\n\n'
                  'Flights: Fewer flights, especially long-haul.\n\n'
                  'Food: More plant-rich meals—lower footprint per calorie on average (Project Drawdown catalogs the evidence).\n\n'
                  'Waste less & buy smart: Repair, reuse, and choose durable goods to cut "embedded" emissions.',
            ),

            _buildSection(
              context,
              '7) How the App Calculates',
              'We use reputable emission factors (electricity, fuels, travel) and convert everything into kg or t CO₂e using IPCC GWPs. We cite sources alongside each factor so you can see the math.',
            ),

            _buildSection(
              context,
              '8) Frequently Asked Questions',
              'Is offsetting enough? Offsets should be last, not first. Reduce what you can, then use high-quality credits only for what\'s left.\n\n'
                  'Why do different sites show different numbers? Methods and data years differ (territorial vs. consumption-based, inclusion of non-CO₂ effects, etc.). We show our sources and assumptions so you can compare.\n\n'
                  'What data do I need? Monthly electricity (kWh), distances by travel mode, flights per year, a rough food pattern, and spending habits. That\'s enough to get a solid estimate.',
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
