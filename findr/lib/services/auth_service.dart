import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Allowed email domains
  static const List<String> allowedDomains = ['nmamit.in'];

  // Current user
  User? get currentUser => _auth.currentUser;
  String? get currentUserId => _auth.currentUser?.uid;

  // Auth state stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Validate institutional email
  bool isInstitutionalEmail(String email) {
    final domain = email.split('@').last.toLowerCase();
    return allowedDomains.contains(domain);
  }

  // Register with email and password
  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!isInstitutionalEmail(email)) {
      throw Exception('Only @nmamit.in email addresses are accepted.');
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Create user document in Firestore
    final user = UserModel(
      userId: credential.user!.uid,
      name: name,
      email: email,
    );

    await _firestore
        .collection('users')
        .doc(credential.user!.uid)
        .set(user.toJson());

    // Send email verification
    await credential.user!.sendEmailVerification();

    // Immediately sign out to force them to log in after verifying
    await _auth.signOut();

    return credential;
  }

  // Login with email and password
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    if (!isInstitutionalEmail(email)) {
      throw Exception('Only @nmamit.in email addresses are accepted.');
    }

    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (!credential.user!.emailVerified) {
      await _auth.signOut();
      throw Exception('Please verify your email before logging in. Check your inbox and spam folder.');
    }

    return credential;
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Get user profile
  Future<UserModel?> getUserProfile(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    if (doc.exists) {
      return UserModel.fromJson(doc.data()!);
    }
    return null;
  }

  // Get current user profile
  Future<UserModel?> getCurrentUserProfile() async {
    if (currentUserId == null) return null;
    var profile = await getUserProfile(currentUserId!);
    if (profile == null && currentUser != null) {
      String email = currentUser!.email ?? '';
      String name = currentUser!.displayName ?? '';
      if (name.isEmpty && email.isNotEmpty) {
        // e.g. aarthik.shetty -> Aarthik Shetty
        name = email.split('@').first.split('.').map((s) => s.isNotEmpty ? '${s[0].toUpperCase()}${s.substring(1)}' : '').join(' ');
      }
      profile = UserModel(
        userId: currentUserId!,
        name: name.isNotEmpty ? name : 'Unknown',
        email: email,
      );
      await _firestore.collection('users').doc(currentUserId!).set(profile.toJson());
    }
    return profile;
  }

  // Update user profile
  Future<void> updateUserProfile(Map<String, dynamic> updates) async {
    if (currentUserId == null) return;
    await _firestore.collection('users').doc(currentUserId!).update(updates);
  }

  // Password reset
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  /// Call this at app startup or on sensitive screens.
  /// Returns false (and signs out) if the user was deleted/disabled from Firebase Console.
  Future<bool> reloadAndVerify() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;
      await user.reload();
      return _auth.currentUser != null;
    } catch (_) {
      await _auth.signOut();
      return false;
    }
  }

  /// Converts any Firebase or custom auth error into a clean, user-friendly message.
  static String parseAuthError(dynamic e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'This email is already registered. Try logging in.';
        case 'invalid-email':
          return 'Invalid email address. Please check and try again.';
        case 'weak-password':
          return 'Password is too weak. Use 8+ chars with upper, lower, numbers & symbols.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password. Please try again.';
        case 'user-not-found':
          return 'No account found with this email.';
        case 'user-disabled':
          return 'This account has been disabled. Contact support.';
        case 'too-many-requests':
          return 'Too many failed attempts. Please wait a moment and try again.';
        case 'network-request-failed':
          return 'No internet connection. Please check your network.';
        case 'internal-error':
          // Firebase password policy violations often surface as internal-error
          return 'Password does not meet requirements. Use 8+ characters with uppercase, lowercase, numbers & symbols.';
        default:
          return e.message ?? 'An error occurred. Please try again.';
      }
    }
    // Plain Exception (our custom throws)
    final msg = e.toString();
    if (msg.startsWith('Exception: ')) return msg.replaceFirst('Exception: ', '');
    return msg;
  }
}
