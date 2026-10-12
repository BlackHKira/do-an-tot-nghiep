// lib/core/auth_service.dart
// Dịch vụ xác thực — bao gồm đăng ký, đăng nhập email/password.
// Sau khi tạo tài khoản thành công, tạo doc users/{uid} trên Firestore
// theo đúng schema của firestore.rules (role='customer', is_active=true...).

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_providers.dart';

/// Kết quả trả về từ các thao tác Auth
class AuthResult {
  final bool success;
  final String? errorMessage;
  const AuthResult.ok() : success = true, errorMessage = null;
  const AuthResult.err(this.errorMessage) : success = false;
}

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  const AuthService(this._auth, this._db);

  // ─── Đăng nhập ───────────────────────────────────────────────────────────

  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return const AuthResult.ok();
    } on FirebaseAuthException catch (e) {
      return AuthResult.err(_authErrorMessage(e.code));
    } catch (e) {
      return AuthResult.err('Đã xảy ra lỗi. Vui lòng thử lại.');
    }
  }

  // ─── Đăng ký ─────────────────────────────────────────────────────────────

  Future<AuthResult> register({
    required String displayName,
    required String phone,
    required String email,
    required String password,
  }) async {
    try {
      // 1. Tạo tài khoản Firebase Auth
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = credential.user!.uid;

      // 2. Cập nhật displayName trên Auth profile
      await credential.user!.updateDisplayName(displayName.trim());

      // 3. Tạo doc users/{uid} trên Firestore (theo schema firestore.rules)
      await _db.collection('users').doc(uid).set({
        'display_name': displayName.trim(),
        'phone': phone.trim(),
        'email': email.trim().toLowerCase(),
        'role': 'customer',
        'is_active': true,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });

      // 4. Đăng xuất ngay sau đăng ký — để user phải đăng nhập lại
      //    (UX: tránh vào thẳng app mà chưa verify gì cả)
      await _auth.signOut();

      return const AuthResult.ok();
    } on FirebaseAuthException catch (e) {
      return AuthResult.err(_authErrorMessage(e.code));
    } catch (e) {
      return AuthResult.err('Không tạo được tài khoản. Vui lòng thử lại.');
    }
  }

  // ─── Đăng xuất ───────────────────────────────────────────────────────────

  Future<void> signOut() => _auth.signOut();

  // ─── Quên mật khẩu ───────────────────────────────────────────────────────

  /// Gửi link đặt lại mật khẩu về email.
  ///
  /// **Mở rộng so với đặc tả:** `FR-01` ghi "đăng ký / đăng nhập bằng email +
  /// mật khẩu", không có yêu cầu khôi phục mật khẩu. Phần này làm vì prototype
  /// đã có (`60-boot.js` — `data-act="fgt"`) và vì Firebase SDK có sẵn, không
  /// phát sinh bảng dữ liệu hay rule nào.
  ///
  /// Trả về `AuthResult.ok()` **cả khi email không tồn tại** — Firebase cũng vậy,
  /// và nói ra điểm này thì lộ danh sách email đã đăng ký. Lỗi thật chỉ là
  /// email sai định dạng hoặc bị chặn.
  Future<AuthResult> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const AuthResult.ok();
    } on FirebaseAuthException catch (e) {
      return AuthResult.err(_authErrorMessage(e.code));
    } catch (e) {
      return const AuthResult.err(
        'Không gửi được. Kiểm tra kết nối mạng rồi thử lại.',
      );
    }
  }

  // ─── Ánh xạ mã lỗi Firebase sang tiếng Việt ─────────────────────────────

  String _authErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Email này chưa được đăng ký.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email hoặc mật khẩu không đúng.';
      case 'email-already-in-use':
        return 'Email này đã được sử dụng.';
      case 'invalid-email':
        return 'Địa chỉ email không hợp lệ.';
      case 'weak-password':
        return 'Mật khẩu quá yếu. Tối thiểu 8 ký tự.';
      case 'too-many-requests':
        return 'Quá nhiều lần thử. Vui lòng thử lại sau.';
      case 'network-request-failed':
        return 'Không có kết nối mạng.';
      case 'operation-not-allowed':
        return 'Chưa bật gửi email đặt lại mật khẩu trên Firebase Console.';
      case 'missing-android-pkg-name':
        return 'Cấu hình Android package name trên Firebase Console.';
      default:
        return 'Lỗi xác thực ($code). Vui lòng thử lại.';
    }
  }
}

/// Provider của AuthService
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    ref.watch(firebaseAuthProvider),
    ref.watch(firestoreProvider),
  );
});
