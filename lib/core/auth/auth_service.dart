import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'secure_session_service.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _normalizeUsername(String username) => username.trim().toLowerCase();

  String _firebaseEmail(String username) =>
      '${_normalizeUsername(username)}@chessbattle.app';

  Future<User> signInWithUsername({
    required String username,
    required String password,
  }) async {
    final normalized = _normalizeUsername(username);
    if (normalized.isEmpty || password.isEmpty) {
      throw const AuthServiceException('أدخل اسم المستخدم وكلمة السر.');
    }

    try {
      final usernameSnapshot = await _firestore
          .collection('usernames')
          .doc(normalized)
          .get();

      if (!usernameSnapshot.exists) {
        throw const AuthServiceException('اسم المستخدم أو كلمة السر غير صحيحة.');
      }

      final credential = await _auth.signInWithEmailAndPassword(
        email: _firebaseEmail(normalized),
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthServiceException('تعذر تسجيل الدخول. حاول مرة أخرى.');
      }

      await SecureSessionService.instance.saveSession(
        uid: user.uid,
        username: normalized,
      );
      return user;
    } on AuthServiceException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          throw const AuthServiceException('اسم المستخدم أو كلمة السر غير صحيحة.');
        case 'network-request-failed':
          throw const AuthServiceException('تأكد من اتصالك بالإنترنت.');
        case 'too-many-requests':
          throw const AuthServiceException('محاولات كثيرة. حاول مرة أخرى لاحقًا.');
        default:
          throw AuthServiceException('تعذر تسجيل الدخول: ${e.message ?? e.code}');
      }
    } on FirebaseException catch (e) {
      throw AuthServiceException('تعذر الاتصال بقاعدة البيانات: ${e.message ?? e.code}');
    }
  }
}

class AuthServiceException implements Exception {
  final String message;
  const AuthServiceException(this.message);

  @override
  String toString() => message;
}
