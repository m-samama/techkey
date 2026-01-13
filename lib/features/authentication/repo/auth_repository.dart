import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> authStateChanges() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    print("Current user: ${FirebaseAuth.instance.currentUser?.uid}");

    print("FULLNAME========$fullName");
    print("EMAIL========$email");
    print("PASSWORD========$password");
    print("REISTER========$cred");

    final uid = cred.user!.uid;
    // optional: update displayName
    await cred.user!.updateDisplayName(fullName);
    // create user doc
    await _db.collection('users').doc(uid).set({
      'fullName': fullName,
      'email': email,
      'memberSince': FieldValue.serverTimestamp(),
    });
    return cred;
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    print("loginCurrent user: ${FirebaseAuth.instance.currentUser?.uid}");
    print("loginEMAIL========$email");
    print("loginPASSWORD========$password");
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<void> signOut() => _auth.signOut();

  Stream<DocumentSnapshot<Map<String, dynamic>>> userDocStream(String uid) {
    return _db.collection('users').doc(uid).snapshots();
  }
}
