import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:flutter/material.dart';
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
                backgroundColor: const Color(0xFF4CAF50),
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
                color: const Color(0xFF4CAF50).withAlpha(30),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.event_note_rounded,
                size: 48,
                color: const Color(0xFF4CAF50).withAlpha(200),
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
          ],
        ),
      ),
    );
  }

  Widget _buildLogsList() {
    return RefreshIndicator(
      onRefresh: _loadLogs,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _logs.length + 1, // +1 for header
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'Your past daily logs',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.communityPostContent.withAlpha(150),
                ),
              ),
            );
          }

          final log = _logs[index - 1];
          return _buildLogCard(log);
        },
      ),
    );
  }

  Widget _buildLogCard(DailyLog log) {
    return GestureDetector(
      onTap: () => context.push('/daily-log-detail', extra: log),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.trackCardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.trackCardBorder),
        ),
        child: Row(
          children: [
            // Date circle
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withAlpha(30),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${_getDayNumber(log.date)}',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF4CAF50),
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
                  Text(
                    'Daily Log - ${_formatDate(log.date)}',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.communityPostContent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.eco_rounded,
                        size: 14,
                        color: context.communityPostContent.withAlpha(150),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${log.calculatedDailyCarbonFootprint.toStringAsFixed(1)} kg CO₂',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 13,
                          color: context.communityPostContent.withAlpha(150),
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
      ),
    );
  }
}
