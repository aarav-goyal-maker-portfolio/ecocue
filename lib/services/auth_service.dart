import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static bool _isInitialized = false;

  static Future<void> _init() async {
    if (!_isInitialized) {
      await _googleSignIn.initialize(
        serverClientId: '10996871263-aehte4ljvf61cmkg2pd4gvm9e183vkdj.apps.googleusercontent.com', // ⬅️ Replace this
      );
      _isInitialized = true;
    }
  }

  static Future<Map<String, dynamic>> signInWithGoogle() async {
    await _init();
    try {
      final account = await _googleSignIn.authenticate(scopeHint: ['email']);
      final auth = account.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: auth.idToken,
        idToken: auth.idToken,
      );

      final userCred = await _auth.signInWithCredential(credential);
      final idToken = await userCred.user?.getIdToken();

      return {
        'success': true,
        'uid': userCred.user?.uid,
        'email': userCred.user?.email,
        'name': userCred.user?.displayName,
        'idToken': idToken,
      };
    } catch (e) {
      return {'success': false, 'message': 'Google sign-in failed: $e'};
    }
  }

  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
