import 'dart:convert';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:video_player/video_player.dart';
import 'package:http/http.dart' as http;

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      // Fetch video URL from splash endpoint
      String? accessToken = await TokenManager.getAccessToken();
      if (accessToken == null) {
        // If no token, try to get video without auth
        _loadVideoWithoutAuth();
        return;
      }

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/feed/splash?limit=1'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final posts = data['data']?['posts'] as List<dynamic>?;
        
        if (posts != null && posts.isNotEmpty) {
          final videoUrl = posts[0]['videoUrl'] as String?;
          
          if (videoUrl != null) {
            _setupVideoPlayer(videoUrl);
          }
        }
      }
    } catch (e) {
      print('Error initializing video: $e');
    }
  }

  Future<void> _loadVideoWithoutAuth() async {
    try {
      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/feed/splash?limit=1'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final posts = data['data']?['posts'] as List<dynamic>?;
        
        if (posts != null && posts.isNotEmpty) {
          final videoUrl = posts[0]['videoUrl'] as String?;
          
          if (videoUrl != null) {
            _setupVideoPlayer(videoUrl);
          }
        }
      }
    } catch (e) {
      print('Error loading video without auth: $e');
    }
  }

  void _setupVideoPlayer(String videoUrl) {
    try {
      _videoController = VideoPlayerController.networkUrl(
        Uri.parse(videoUrl),
      )
        ..setLooping(true)
        ..setVolume(0.0);
      
      // Add error listener
      _videoController!.addListener(() {
        if (_videoController!.value.hasError) {
          print('Video player error: ${_videoController!.value.errorDescription}');
          // Silently fail - video is optional background
        }
      });
      
      _videoController!.initialize().then((_) {
        if (mounted && !_videoController!.value.hasError) {
          setState(() {});
          _videoController?.play();
        }
      }).catchError((error) {
        print('Error initializing video: $error');
        // Silently fail - video is optional background
      });
    } catch (e) {
      print('Error setting up video player: $e');
      // Silently fail - video is optional background
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Video background
          if (_videoController != null && _videoController!.value.isInitialized)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoController!.value.size.width,
                  height: _videoController!.value.size.height,
                  child: VideoPlayer(_videoController!),
                ),
              ),
            ),
          // Black translucent overlay
          Container(
            color: Colors.black.withOpacity(0.4),
          ),
          // Gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.welcomeGradientStart,
                  AppColors.welcomeGradientEnd,
                ],
              ),
            ),
          ),
          // Foreground content
          Column(
            children: [
              const SizedBox(height: 170),
              // Title + Subtitle
              Column(
                children: [
                  Text(
                    'EcoCue',
                    style: TextStyle(
                      fontFamily: 'Raleway',
                      fontSize: MediaQuery.of(context).size.width * 0.12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  )
                      .animate()
                      .fadeIn(duration: 800.ms, curve: Curves.easeOut)
                      .slideY(begin: -0.3, end: 0, duration: 800.ms, curve: Curves.easeOut),
                  const SizedBox(height: 3),
                  Text(
                    'Breathe In Wellness. Exhale Impact.',
                    style: TextStyle(
                      fontFamily: 'Times New Roman',
                      fontSize: MediaQuery.of(context).size.width * 0.037,
                      color: AppColors.welcomeSubtitleText,
                    ),
                    textAlign: TextAlign.center,
                  )
                      .animate()
                      .fadeIn(duration: 600.ms, delay: 300.ms, curve: Curves.easeOut)
                      .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 300.ms, curve: Curves.easeOut),
                ],
              ),
              const SizedBox(height: 370),
              // Button
              Center(child: GetStartedButton())
                  .animate()
                  .fadeIn(duration: 500.ms, delay: 800.ms)
                  .scale(begin: Offset(0.8, 0.8), end: Offset(1.0, 1.0), duration: 500.ms, delay: 800.ms, curve: Curves.easeOutBack),
              const Spacer(flex: 1),
            ],
          ),
        ],
      ),
    );
  }
}

class GetStartedButton extends StatelessWidget {
  const GetStartedButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.push('/onboarding');
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: MediaQuery.of(context).size.height * 0.008,
          horizontal: MediaQuery.of(context).size.width * 0.06,
        ),
        decoration: BoxDecoration(
          color: AppColors.welcomeGetStartedButtonBg,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Get Started',
              style: TextStyle(
                fontFamily: 'Raleway',
                fontSize: MediaQuery.of(context).size.height * 0.034,
                fontWeight: FontWeight.w600,
                color: Colors.green.shade900,
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_right_alt, color: Colors.green.shade900, size: 40),
          ],
        ),
      ),
    );
  }
}
