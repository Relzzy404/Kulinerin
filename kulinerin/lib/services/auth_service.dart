import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String?> register({
    required String nama, // Tambahkan parameter nama di sini
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Simpan data ke Firestore menggunakan uid dari Firebase Auth
      await _firestore
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
        'nama': nama, // Gunakan parameter nama dari form, bukan email.split
        'email': email,
        'role': 'user', // Default role untuk pendaftar baru
      });

      return null; // Mengembalikan null jika berhasil tanpa error
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<UserCredential?> login({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      print("LOGIN ERROR: ${e.code}");
      print("LOGIN MESSAGE: ${e.message}");
      return null;
    }
  }
}