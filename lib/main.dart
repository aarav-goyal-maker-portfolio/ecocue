import 'package:ecohealth/app/app.dart';
import 'package:ecohealth/app/app_startup.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation to portrait only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Start Firebase + notifications initialization in background.
  // WelcomePage provides the visible splash while this runs.
  unawaited(AppStartup.ensureInitialized());

  runApp(const MyApp());
}
