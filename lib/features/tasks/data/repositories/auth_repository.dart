import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_first_app/features/tasks/services/secure_storage_service.dart';

class AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AuthRepository(this._auth);

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ✅ LOGIN
  Future<UserCredential> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    await SecureStorageService.saveUserSession(
      userId: credential.user!.uid,
      email: email,
    );
    return credential;
  }

  // ✅ CORE REGISTER & PROFILE DOCUMENT CREATION
  Future<void> signUpWithProfile({
    required String email,
    required String password,
    required String? base64Photo,
  }) async {
    // 1. Initial Authentication Record Setup
    final UserCredential credential = await _auth
        .createUserWithEmailAndPassword(email: email, password: password);

    final User? user = credential.user;

    if (user != null) {
      // 2. Document creation via .set() directly inside the data repository layer
      await _db.collection("users").doc(user.uid).set({
        "email": email,
        "photoUrl": base64Photo,
        "createdAt": FieldValue.serverTimestamp(),
      });

      // 3. Force immediate log-out to block the automatic application routing stream
      await signOut();
    }
  }

  // ✅ LOGOUT
  Future<void> signOut() async {
    await _auth.signOut();
    await SecureStorageService.clearUserSession();
  }
}
