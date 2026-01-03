import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class DailyLogHistoryPage extends StatefulWidget {
  const DailyLogHistoryPage({super.key});

  @override
  State<DailyLogHistoryPage> createState() => _DailyLogHistoryPageState();
}

class _DailyLogHistoryPageState extends State<DailyLogHistoryPage> {
  bool _isLoading = true;
  List<DailyLog> _logs = [];
  String? _errorMessage;

  // Theme-aware accent color
  Color get _accentColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
  }

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final logs = await WeeklySummaryService.getLogHistory(days: 30);

      if (mounted) {
        setState(() {
          _logs = logs;
          _logs.sort((a, b) => b.date.compareTo(a.date)); // Most recent first
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load logs: $e';
          _isLoading = false;
        });
      }
    }
  }

  String _formatDate(String dateString) {
    try {
      final parts = dateString.split('-');
      final date = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
    } catch (e) {
      return dateString;
    }
  }

  int _getDayNumber(String dateString) {
    try {
      final parts = dateString.split('-');
      return int.parse(parts[2]);
    } catch (e) {
      return 0;
    }
  }

  String _getMonthYear(String dateString) {
    try {
      final parts = dateString.split('-');
      final date = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      final months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
      return '${months[date.month - 1]} ${date.year}';
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.communityPostContent),
          onPressed: () {
            HapticFeedback.lightImpact();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
        title: Text(
          'Log History',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: context.communityPostContent,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add_circle_outline, color: _accentColor),
            onPressed: () {
              HapticFeedback.lightImpact();
              context.push('/daily-log');
            },
            tooltip: 'New Log',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? _buildErrorState()
              : _logs.isEmpty
                  ? _buildEmptyState()
                  : _buildLogsList(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: context.communityPostContent.withAlpha(100),
            ),
            const SizedBox(height: 16),
            Text(
              'Something went wrong',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: context.communityPostContent,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.communityPostContent.withAlpha(150),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadLogs,
              style: ElevatedButton.styleFrom(
                backgroundColor: _accentColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Try Again',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: _accentColor.withAlpha(30),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.event_note_rounded,
                size: 48,
                color: _accentColor.withAlpha(200),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No logs yet',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: context.communityPostContent,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start logging your daily activities to see your history here',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.communityPostContent.withAlpha(150),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                context.push('/daily-log');
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'Create Your First Log',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accentColor,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogsList() {
    // Group logs by month
    final Map<String, List<DailyLog>> groupedLogs = {};
    for (final log in _logs) {
      final monthYear = _getMonthYear(log.date);
      groupedLogs.putIfAbsent(monthYear, () => []).add(log);
    }

    return RefreshIndicator(
      onRefresh: _loadLogs,
      color: _accentColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: groupedLogs.length,
        itemBuilder: (context, index) {
          final monthYear = groupedLogs.keys.elementAt(index);
          final monthLogs = groupedLogs[monthYear]!;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (index > 0) const SizedBox(height: 16),
              // Month header
              Padding(
                padding: const EdgeInsets.only(bottom: 12, left: 4),
                child: Text(
                  monthYear,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: context.communityPostContent.withAlpha(180),
                  ),
                ),
              ),
              // Logs for this month
              ...monthLogs.map((log) => _buildLogCard(log)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLogCard(DailyLog log) {
    final breakdown = log.carbonBreakdown;
    final isV2 = log.isV2Format;

    // Build breakdown items for display
    final breakdownItems = <_BreakdownItem>[];

    if (isV2) {
      // V2 format - show all 8 categories
      if (breakdown.transport > 0) {
        breakdownItems.add(_BreakdownItem('Transport', breakdown.transport, Icons.directions_car_rounded, const Color(0xFF2196F3)));
      }
      if (breakdown.electricity > 0) {
        breakdownItems.add(_BreakdownItem('Electricity', breakdown.electricity, Icons.bolt_rounded, const Color(0xFFFF9800)));
      }
      if (breakdown.homeFuels > 0) {
        breakdownItems.add(_BreakdownItem('Home Fuels', breakdown.homeFuels, Icons.local_fire_department_rounded, const Color(0xFFE91E63)));
      }
      if (breakdown.food > 0) {
        breakdownItems.add(_BreakdownItem('Food', breakdown.food, Icons.restaurant_rounded, const Color(0xFF4CAF50)));
      }
      if (breakdown.flights > 0) {
        breakdownItems.add(_BreakdownItem('Flights', breakdown.flights, Icons.flight_rounded, const Color(0xFF9C27B0)));
      }
      if (breakdown.hotels > 0) {
        breakdownItems.add(_BreakdownItem('Hotels', breakdown.hotels, Icons.hotel_rounded, const Color(0xFF00BCD4)));
      }
      if (breakdown.water > 0) {
        breakdownItems.add(_BreakdownItem('Water', breakdown.water, Icons.water_drop_rounded, const Color(0xFF03A9F4)));
      }
      if (breakdown.lifestyle > 0) {
        breakdownItems.add(_BreakdownItem('Lifestyle', breakdown.lifestyle, Icons.devices_rounded, const Color(0xFF795548)));
      }
    } else {
      // V1 format - show legacy categories
      if (breakdown.transport > 0) {
        breakdownItems.add(_BreakdownItem('Transport', breakdown.transport, Icons.directions_car_rounded, const Color(0xFF2196F3)));
      }
      if (breakdown.electricity > 0) {
        breakdownItems.add(_BreakdownItem('Electricity', breakdown.electricity, Icons.bolt_rounded, const Color(0xFFFF9800)));
      }
      if (breakdown.diet > 0) {
        breakdownItems.add(_BreakdownItem('Diet', breakdown.diet, Icons.restaurant_rounded, const Color(0xFF4CAF50)));
      }
      if (breakdown.lifestyle > 0) {
        breakdownItems.add(_BreakdownItem('Lifestyle', breakdown.lifestyle, Icons.home_rounded, const Color(0xFF795548)));
      }
    }

    // Sort by value descending and take top 4
    breakdownItems.sort((a, b) => b.value.compareTo(a.value));
    final topItems = breakdownItems.take(4).toList();

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/daily-log-detail', extra: log);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.trackCardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.trackCardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Date circle
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _accentColor.withAlpha(30),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${_getDayNumber(log.date)}',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _accentColor,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                // Date and carbon footprint
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _formatDate(log.date),
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: context.communityPostContent,
                              ),
                            ),
                          ),
                          // V2 badge
                          if (isV2)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _accentColor.withAlpha(30),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'v2',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: _accentColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.eco_rounded,
                            size: 16,
                            color: _accentColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${log.calculatedDailyCarbonFootprint.toStringAsFixed(1)} kg CO₂',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: context.communityPostContent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Arrow icon
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.communityPostContent.withAlpha(100),
                  size: 24,
                ),
              ],
            ),

            // Breakdown preview
            if (topItems.isNotEmpty) ...[
              const SizedBox(height: 12),
              Divider(color: context.trackCardBorder, height: 1),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: topItems.map((item) => _buildBreakdownChip(item)).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownChip(_BreakdownItem item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: item.color.withAlpha(20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: item.color.withAlpha(60)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            item.icon,
            size: 14,
            color: item.color,
          ),
          const SizedBox(width: 4),
          Text(
            item.value.toStringAsFixed(1),
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: item.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownItem {
  final String label;
  final double value;
  final IconData icon;
  final Color color;

  _BreakdownItem(this.label, this.value, this.icon, this.color);
}
