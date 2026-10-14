import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'cloudinary_service.dart';
import 'package:chess_battle/core/auth/secure_session_service.dart';

class RegistrationService {
  RegistrationService._();

  static final RegistrationService instance =
  RegistrationService._();

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  String normalizeUsername(
      String username,
      ) {
    return username
        .trim()
        .toLowerCase();
  }

  String _firebaseEmail(
      String username,
      ) {
    return '${normalizeUsername(username)}@chessbattle.app';
  }

  Future<void> registerUser({
    required String username,
    required String password,
    required String displayName,
    required int blitzRating,
    required int bulletRating,
    required int rapidRating,
    required int classicRating,
    required File profileImage,
  }) async {
    final normalizedUsername =
    normalizeUsername(username);

    User? user;

    try {
      // ============================================================
      // 1. Check username
      // ============================================================

      final usernameRef =
      _firestore
          .collection('usernames')
          .doc(normalizedUsername);

      final usernameSnapshot =
      await usernameRef.get();

      if (usernameSnapshot.exists) {
        throw RegistrationException(
          'اسم المستخدم مستخدم بالفعل.',
        );
      }

      // ============================================================
      // 2. Create Firebase Auth user
      // ============================================================

      final credential =
      await _auth
          .createUserWithEmailAndPassword(
        email: _firebaseEmail(
          normalizedUsername,
        ),
        password: password,
      );

      user = credential.user;

      if (user == null) {
        throw RegistrationException(
          'تعذر إنشاء الحساب.',
        );
      }

      print(
        '1 - Firebase user created',
      );

      // ============================================================
      // 3. Save username
      // ============================================================

      await usernameRef.set({
        'uid': user.uid,
        'username': normalizedUsername,
        'createdAt':
        FieldValue.serverTimestamp(),
      });

      print(
        '2 - username saved successfully',
      );

      // ============================================================
      // 4. Upload profile image
      // ============================================================

      final photoUrl =
      await CloudinaryService.instance
          .uploadProfileImage(
        image: profileImage,
      );

      print(
        '3 - Cloudinary upload success: $photoUrl',
      );

      // ============================================================
      // 5. Save user profile
      // ============================================================

      await _firestore
          .collection('users')
          .doc(user.uid)
          .set({
        'uid': user.uid,
        'username':
        normalizedUsername,
        'displayName':
        displayName.trim(),
        'photoUrl': photoUrl,

        'blitzRating': blitzRating,
        'bulletRating': bulletRating,
        'rapidRating': rapidRating,
        'classicRating': classicRating,

        'wins': 0,
        'losses': 0,
        'draws': 0,
        'tournamentsPlayed': 0,
        'totalTournamentsWon': 0,

        'createdAt':
        FieldValue.serverTimestamp(),

        'updatedAt':
        FieldValue.serverTimestamp(),
      });

      print(
        '4 - Firestore user profile saved',
      );

      // ============================================================
      // 6. Update Firebase Auth profile
      // ============================================================

      await user.updateDisplayName(
        displayName.trim(),
      );

      await user.updatePhotoURL(
        photoUrl,
      );

      await user.reload();

      print(
        '5 - Firebase profile updated',
      );

      // Save local session metadata. Firebase Auth persists the actual session.
      await SecureSessionService.instance.saveSession(
        uid: user.uid,
        username: normalizedUsername,
      );
    } catch (e) {
      // ============================================================
      // Cleanup
      // ============================================================

      if (user != null) {
        try {
          await _firestore
              .collection('usernames')
              .doc(normalizedUsername)
              .delete();
        } catch (_) {}

        try {
          await _firestore
              .collection('users')
              .doc(user.uid)
              .delete();
        } catch (_) {}

        try {
          await user.delete();
        } catch (_) {}
      }

      // ============================================================
      // Registration Exception
      // ============================================================

      if (e is RegistrationException) {
        rethrow;
      }

      // ============================================================
      // Cloudinary Exception
      // ============================================================

      if (e is CloudinaryException) {
        throw RegistrationException(
          e.message,
        );
      }

      // ============================================================
      // Firebase Auth
      // ============================================================

      if (e is FirebaseAuthException) {
        throw RegistrationException(
          _authErrorMessage(e.code),
        );
      }

      // ============================================================
      // Firestore
      // ============================================================

      if (e is FirebaseException) {
        throw RegistrationException(
          'خطأ Firebase: '
              '${e.code}'
              '${e.message != null ? '\n${e.message}' : ''}',
        );
      }

      // ============================================================
      // Unknown
      // ============================================================

      throw RegistrationException(
        'حدث خطأ غير متوقع: $e',
      );
    }
  }

  String _authErrorMessage(
      String code,
      ) {
    switch (code) {
      case 'email-already-in-use':
        return 'اسم المستخدم مستخدم بالفعل.';

      case 'weak-password':
        return 'كلمة المرور ضعيفة.';

      case 'invalid-email':
        return 'بيانات الحساب غير صحيحة.';

      case 'operation-not-allowed':
        return 'تسجيل الدخول بكلمة المرور غير مفعّل.';

      case 'network-request-failed':
        return 'تأكد من اتصالك بالإنترنت.';

      default:
        return 'تعذر إنشاء الحساب.';
    }
  }
}

class RegistrationException
    implements Exception {
  final String message;

  RegistrationException(this.message);

  @override
  String toString() => message;
}