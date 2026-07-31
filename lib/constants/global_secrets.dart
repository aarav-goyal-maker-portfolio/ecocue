import 'package:ecohealth/services/api_service.dart';
class GlobalSecrets {
  
  static const String backendUrlSocialLogin = '${ApiService.baseUrl}/api/auth/social-login';
  static const String backendUrlLogin = '${ApiService.baseUrl}/api/auth/login';
  static const String backendUrlSignUp = '${ApiService.baseUrl}/api/auth/signup';
  static const String backendResetPassword = '${ApiService.baseUrl}/api/auth/reset-password';

  static const String backendRetrivePosts = '${ApiService.baseUrl}/api/feed/posts';
  static const String firebaseApiKey = 'AIzaSyAGTLCIlYVn3QcQJbV7mJ0wZx7BgCgvbIM';
  
}