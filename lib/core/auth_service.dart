// lib/core/auth_service.dart
// Dịch vụ xác thực — bao gồm đăng ký, đăng nhập email/password.
// Sau khi tạo tài khoản thành công, tạo doc users/{uid} trên Firestore
// theo đúng schema của firestore.rules (role='customer', is_active=true...).

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'app_config.dart';
import 'firebase_providers.dart';

/// Kết quả trả về từ các thao tác Auth
class AuthResult {
  final bool success;
  final String? errorMessage;
  const AuthResult.ok() : success = true, errorMessage = null;
  const AuthResult.err(this.errorMessage) : success = false;
}

/// Kết quả kiểm tra link đặt lại mật khẩu từ email.
///
/// Tách `email` với `problem` vì hai thứ này khác nghĩa hoàn toàn: link hợp lệ
/// thì có (hoặc không có) email, link chết thì có lý do. Gộp chung một `String?`
/// sẽ mất email hoặc phải dùng chuỗi rỗng làm ký hiệu.
class ResetCodeCheck {
  const ResetCodeCheck.valid([this.email]) : problem = null;
  const ResetCodeCheck.invalid(this.problem) : email = null;

  /// Email của tài khoản. Có thể `null` dù link hợp lệ, khi payload Firebase
  /// không kèm email — bước `confirmPasswordReset` mới là chốt chặn cuối.
  final String? email;

  /// Vì sao link không dùng được; `null` khi link hợp lệ.
  final String? problem;

  bool get isValid => problem == null;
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
    String gender = 'Khác',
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

      // 3. Tạo doc users/{uid} trên Firestore (theo schema firestore.rules).
      // `gender` phải cùng `set()` với doc mới: `update()` trên doc chưa tồn tại
      // sẽ fail, còn `update` từ thời điểm đăng ký thì chạy qua `role()` của
      // rules để đọc chính doc đang ghi — vòng lặp. Nên ghi sẵn khi tạo.
      await _db.collection('users').doc(uid).set({
        'display_name': displayName.trim(),
        'phone': phone.trim(),
        'email': email.trim().toLowerCase(),
        'gender': gender,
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
    final trimmed = email.trim();
    final workerBase = normalizeAuthResetWorkerUrl(authResetWorkerUrl);
    if (workerBase.isNotEmpty) {
      return postPasswordResetToWorker(
        workerBaseUrl: workerBase,
        email: trimmed,
        origin: kIsWeb ? Uri.base.origin : resetContinueUrl,
      );
    }

    try {
      await _auth.sendPasswordResetEmail(
        email: trimmed,
        // Không có `ActionCodeSettings` thì Firebase gửi link về URL mặc định
        // của project — mở ra chỉ về trang chủ, không có gì xảy ra. `url` quyết
        // định nơi link quay về, `handleCodeInApp` bảo app tự xử lý thay vì nhảy
        // qua trang trung gian của Firebase.
        // KHÔNG đặt `dynamicLinkDomain`: Firebase Dynamic Links đã ngừng hoạt
        // động, đặt vào sẽ khiến link không bấm được.
        actionCodeSettings: ActionCodeSettings(
          url: resetContinueUrl,
          handleCodeInApp: true,
        ),
      );
      return const AuthResult.ok();
    } on FirebaseAuthException catch (e) {
      return AuthResult.err(_authErrorMessage(e.code));
    } catch (e) {
      return const AuthResult.err(
        'Không gửi được. Kiểm tra kết nối mạng rồi thử lại.',
      );
    }
  }

  /// Gửi yêu cầu đặt lại mật khẩu qua Cloudflare Worker để email trỏ thẳng
  /// về `/auth/action` trên frontend DHHShop.
  static Future<AuthResult> postPasswordResetToWorker({
    required String workerBaseUrl,
    required String email,
    required String origin,
    http.Client? httpClient,
  }) async {
    final client = httpClient ?? http.Client();
    try {
      final resp = await client
          .post(
            Uri.parse('$workerBaseUrl/reset-password'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email.trim(), 'origin': origin}),
          )
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode == 200) {
        return const AuthResult.ok();
      }

      String? code;
      String? serverMessage;
      try {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map<String, dynamic>) {
          code = decoded['code']?.toString();
          serverMessage = decoded['error']?.toString();
        }
      } catch (_) {}

      if (resp.statusCode == 400 && code == 'invalid-email') {
        return const AuthResult.err('Địa chỉ email không hợp lệ.');
      }
      if (resp.statusCode == 429 || code == 'too-many-requests') {
        return const AuthResult.err(
          'Quá nhiều lần thử. Vui lòng thử lại sau.',
        );
      }
      if (serverMessage != null && serverMessage.isNotEmpty) {
        return AuthResult.err(serverMessage);
      }
      return const AuthResult.err(
        'Không gửi được email đặt lại mật khẩu. Vui lòng thử lại sau.',
      );
    } catch (_) {
      return const AuthResult.err(
        'Không gửi được. Kiểm tra kết nối mạng rồi thử lại.',
      );
    } finally {
      if (httpClient == null) {
        client.close();
      }
    }
  }

  /// Kiểm tra `oobCode` từ link email còn hạn và lấy email của tài khoản.
  ///
  /// Gọi khi mở màn đặt lại mật khẩu. Link hết hạn, đã dùng và link sai đều
  /// dẫn về cùng một màn "không dùng được, hãy gửi lại".
  Future<ResetCodeCheck> checkResetCode(String oobCode) async {
    try {
      // `checkActionCode` nhận thẳng chuỗi oobCode. `info.data` là
      // `Map<String, dynamic>` nên lấy email bằng key, và kiểm tra kiểu cho
      // chắc vì payload do Firebase trả về.
      final info = await _auth.checkActionCode(oobCode);
      final email = info.data['email'];
      return ResetCodeCheck.valid(
        email is String && email.isNotEmpty ? email : null,
      );
    } on FirebaseAuthException catch (e) {
      return ResetCodeCheck.invalid(
        switch (e.code) {
          'expired-action-code' => _expiredMessage,
          'invalid-action-code' => _invalidCodeMessage,
          _ => _unknownCodeMessage,
        },
      );
    } catch (_) {
      return ResetCodeCheck.invalid(_unknownCodeMessage);
    }
  }

  /// Đặt mật khẩu mới bằng `oobCode` lấy từ link email.
  ///
  /// Trả về chuỗi lỗi để hiện, hoặc `null` nghĩa là thành công.
  Future<String?> confirmResetPassword({
    required String oobCode,
    required String newPassword,
  }) async {
    try {
      await _auth.confirmPasswordReset(
        code: oobCode,
        newPassword: newPassword,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return _authErrorMessage(e.code);
    } catch (_) {
      return 'Không đổi được mật khẩu. Vui lòng thử lại.';
    }
  }

  // ─── Ánh xạ mã lỗi Firebase sang tiếng Việt ─────────────────────────────

  static const _expiredMessage =
      'Link đặt lại mật khẩu đã hết hạn (hiện 1 giờ). Hãy gửi lại link mới.';
  static const _invalidCodeMessage =
      'Link không hợp lệ hoặc đã dùng một lần. Hãy gửi lại link mới.';
  static const _unknownCodeMessage =
      'Không kiểm tra được link. Hãy gửi lại link mới.';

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
      // Link email trỏ về địa chỉ chưa được duyệt — rất dễ gặp khi mới dựng
      // luồng quên mật khẩu, và trước đây rơi vào `default` nên chỉ hiện mã
      // lỗi thô chứ không nói cần làm gì.
      case 'unauthorized-domain':
        return 'Địa chỉ trong link chưa được Firebase cho phép. Thêm domain vào '
            'Authentication → Settings → Authorized domains trên Firebase Console.';
      case 'expired-action-code':
        return _expiredMessage;
      case 'invalid-action-code':
        return _invalidCodeMessage;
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
