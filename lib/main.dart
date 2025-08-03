import 'package:ecohealth/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:ecohealth/services/notification_service.dart'; // Add this import

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation to portrait only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize Notification Service
  await NotificationService.initialize();

  runApp(MyApp());
}


  // Future<void> _fetchDashboardData() async {
  //   try {
  //     String? accessToken = await _getAccessToken();
  //     if (accessToken == null) return;

  //     final response = await http.get(
  //       Uri.parse(
  //         'https://bckn.bytespheredigital.com/api/onboarding/dashboard',
  //       ),
  //       headers: {
  //         'Content-Type': 'application/json',
  //         'Authorization': 'Bearer $accessToken',
  //       },
  //     );

  //     if (response.statusCode == 200) {
  //       final dashboardData = json.decode(response.body);
  //       // Handle dashboard data - you might want to pass this to the dashboard page
  //       print('Dashboard data received: $dashboardData');
  //     }
  //   } catch (e) {
  //     print('Error fetching dashboard data: $e');
  //   }
  // }

  // //TODO
  // // void _showSubmissionSuccess(Map<String, dynamic> responseData) {
  // //   final carbonData = responseData['carbonData'];
  // //   final gamificationBonus = responseData['gamificationBonus'];
