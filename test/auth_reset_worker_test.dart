import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:do_an_tot_nghiem/core/app_config.dart';
import 'package:do_an_tot_nghiem/core/auth_service.dart';

void main() {
  group('normalizeAuthResetWorkerUrl', () {
    test('trả rỗng khi input rỗng hoặc toàn khoảng trắng', () {
      expect(normalizeAuthResetWorkerUrl(''), '');
      expect(normalizeAuthResetWorkerUrl('   '), '');
    });

    test('tự thêm https:// khi thiếu scheme và bỏ dấu / cuối', () {
      expect(
        normalizeAuthResetWorkerUrl('auth-reset.blackkira2004.workers.dev/'),
        'https://auth-reset.blackkira2004.workers.dev',
      );
      expect(
        normalizeAuthResetWorkerUrl('  https://example.com///  '),
        'https://example.com',
      );
      expect(
        normalizeAuthResetWorkerUrl('http://127.0.0.1:8788/'),
        'http://127.0.0.1:8788',
      );
    });
  });

  group('AuthService.postPasswordResetToWorker', () {
    test('gửi POST /reset-password kèm email và origin, trả ok khi 200', () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;

      final client = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final result = await AuthService.postPasswordResetToWorker(
        workerBaseUrl: 'https://auth-reset.blackkira2004.workers.dev',
        email: '  khach@dhhshop.vn  ',
        origin: 'https://hddshop-bea07.web.app',
        httpClient: client,
      );

      expect(result.success, isTrue);
      expect(result.errorMessage, isNull);
      expect(
        capturedUri.toString(),
        'https://auth-reset.blackkira2004.workers.dev/reset-password',
      );
      expect(capturedBody['email'], 'khach@dhhshop.vn');
      expect(capturedBody['origin'], 'https://hddshop-bea07.web.app');
    });

    test('trả thông báo tiếng Việt khi 400 invalid-email', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({'ok': false, 'code': 'invalid-email'}),
          400,
        );
      });

      final result = await AuthService.postPasswordResetToWorker(
        workerBaseUrl: 'https://auth-reset.blackkira2004.workers.dev',
        email: 'sai-dinh-dang',
        origin: 'https://hddshop-bea07.web.app',
        httpClient: client,
      );

      expect(result.success, isFalse);
      expect(result.errorMessage, 'Địa chỉ email không hợp lệ.');
    });

    test('trả thông báo giới hạn tần suất khi 429', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({'ok': false, 'code': 'too-many-requests'}),
          429,
        );
      });

      final result = await AuthService.postPasswordResetToWorker(
        workerBaseUrl: 'https://auth-reset.blackkira2004.workers.dev',
        email: 'khach@dhhshop.vn',
        origin: 'https://hddshop-bea07.web.app',
        httpClient: client,
      );

      expect(result.success, isFalse);
      expect(
        result.errorMessage,
        'Quá nhiều lần thử. Vui lòng thử lại sau.',
      );
    });

    test('trả lỗi mạng thân thiện khi client ném exception', () async {
      final client = MockClient((_) async {
        throw Exception('network down');
      });

      final result = await AuthService.postPasswordResetToWorker(
        workerBaseUrl: 'https://auth-reset.blackkira2004.workers.dev',
        email: 'khach@dhhshop.vn',
        origin: 'https://hddshop-bea07.web.app',
        httpClient: client,
      );

      expect(result.success, isFalse);
      expect(
        result.errorMessage,
        'Không gửi được. Kiểm tra kết nối mạng rồi thử lại.',
      );
    });
  });
}
