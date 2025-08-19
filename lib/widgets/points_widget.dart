import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class PointsWidget extends StatefulWidget {
  const PointsWidget({Key? key}) : super(key: key);

  @override
  State<PointsWidget> createState() => _PointsWidgetState();
}

class _PointsWidgetState extends State<PointsWidget> {
  int _points = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPoints();
  }

  Future<void> _fetchPoints() async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/gamification/profile'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _points = data['gamification']['ecoPoints'] ?? 0;
          _isLoading = false;
        });
      } else {
        setState(() {
          _points = 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _points = 0;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Daily Challenges',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: context.signUpTextHeader,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: context.dashboardBackground,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: context.communityPostContent,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.eco,
                color: context.communityPostContent,
                size: 20,
              ),
              const SizedBox(width: 6),
              _isLoading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.communityPostContent,
                      ),
                    )
                  : Text(
                      '$_points',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: context.communityPostContent,
                      ),
                    ),
            ],
          ),
        ),
      ],
    );
  }
}

class PointsWidgetDashboard extends StatefulWidget {
  const PointsWidgetDashboard({Key? key}) : super(key: key);

  @override
  State<PointsWidgetDashboard> createState() => _PointsWidgetDashboardState();
}

class _PointsWidgetDashboardState extends State<PointsWidgetDashboard> {
  int _points = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPoints();
  }

  Future<void> _fetchPoints() async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/gamification/profile'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _points = data['gamification']['ecoPoints'] ?? 0;
          _isLoading = false;
        });
      } else {
        setState(() {
          _points = 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _points = 0;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: context.dashboardBackground,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: context.communityPostContent,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.eco,
            color: context.communityPostContent,
            size: 20,
          ),
          const SizedBox(width: 6),
          _isLoading
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.communityPostContent,
                  ),
                )
              : Text(
                  '$_points',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: context.communityPostContent,
                  ),
                ),
        ],
      ),
    );
  }
}