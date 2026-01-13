import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:keyapp/features/authentication/repo/auth_repository.dart';
import 'package:keyapp/features/home/repo/key_repository.dart';


final authRepoProvider = Provider((ref) => AuthRepository());
final keyRepoProvider = Provider((ref) => KeyRepository());

final authStateProvider = StreamProvider<User?>((ref) => ref.watch(authRepoProvider).authStateChanges());

final userDocProvider = StreamProvider.family<DocumentSnapshot<Map<String, dynamic>>?, String>((ref, uid) {
  return ref.watch(authRepoProvider).userDocStream(uid);
});

final userKeysProvider = StreamProvider.family<List<KeyItem>, String>((ref, uid) {
  return ref.watch(keyRepoProvider).userKeysStream(uid);
});
