// lib/features/auth/reset_password_screen.dart
// Màn đặt lại mật khẩu — mở ra từ link trong email "quên mật khẩu".
//
// Link Firebase gửi về có dạng `https://site/?oobCode=XXX&mode=resetPassword`.
// App dùng hash routing nên vị trí lúc khởi động vẫn là `/`; `router.dart` bắt
// `oobCode` trong `Uri.base` rồi chuyển sang route này.
//
// Ba trạng thái:
//   • link hết hạn / đã dùng / sai → nói rõ và cho gửi lại, không có ô nhập
//   • link hợp lệ                → hiện email + ô mật khẩu mới + xác nhận
//   • đổi xong                   → báo thành công, quay về đăng nhập
//
// Ngoài `CustomerShell`: đây là màn xác thực, không có header/footer cửa hàng —
// cùng cách `/login` được bố trí.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth_service.dart';
import '../../core/firebase_providers.dart';
import '../../core/theme.dart';

const _brandBlue = Color(0xFF1D4ED8);
const _inkMuted = Color(0xFF64748B);
const _line2 = Color(0xFFCBD5E1);

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({this.oobCode, super.key});

  /// Mã lấy từ query của link email. Truyền vào constructor để test dựng
  /// được mà không cần dựng router thật.
  final String? oobCode;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _obscure = true;
  bool _checking = true;
  bool _saving = false;

  /// Email lấy từ `checkActionCode` — chỉ dùng để cho khách biết đang đặt mật
  /// khẩu cho tài khoản nào.
  String? _email;

  /// Link không dùng được → hiện nguyên màn thông báo, không có ô nhập.
  /// Tách khỏi [_problem] vì lỗi lúc *lưu* vẫn phải giữ nguyên form để khách
  /// sửa, còn link chết thì sửa cũng vô ích.
  String? _deadLink;

  /// Lỗi hiện dưới ô nhập.
  String? _problem;

  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final code = widget.oobCode;
    if (code == null || code.isEmpty) {
      setState(() {
        _checking = false;
        _deadLink = 'Link không có mã đặt lại mật khẩu. Hãy gửi lại link mới.';
      });
      return;
    }

    final check = await ref.read(authServiceProvider).checkResetCode(code);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _email = check.email;
      _deadLink = check.problem;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_saving) return;

    setState(() {
      _saving = true;
      _problem = null;
    });

    final error = await ref.read(authServiceProvider).confirmResetPassword(
          oobCode: widget.oobCode!,
          newPassword: _password.text,
        );
    if (!mounted) return;

    // Firebase KHÔNG kết thúc phiên khi đổi mật khẩu thành công — refresh
    // token cũ vẫn còn hiệu lực. Giữ nó lại thì route guard đá `/login` về
    // trang chủ (`route_guard_policy.dart`), khiến nút "Đi đăng nhập" không bao
    // giờ tới được màn đăng nhập, và khách cũng không đăng nhập lại được để
    // kiểm chứng mật khẩu mới.
    //
    // Đăng xuất ở đây chứ không phải trong nút bấm: guard đọc trạng thái qua
    // `authStateChanges()`, nếu vừa đăng xuất xong điều hướng luôn thì guard
    // còn chưa kịp cập nhật và vẫn đá. Ở đây màn thành công hiện ra vài giây
    // sau nên guard chắc chắn đã là `signedOut`.
    if (error == null) {
      await ref.read(authServiceProvider).signOut();
      if (!mounted) return;
    }

    setState(() {
      _saving = false;
      if (error == null) {
        _done = true;
      } else {
        _problem = error;
      }
    });
  }

  /// Rời màn này về đúng chỗ người dùng cần.
  ///
  /// Đang đăng nhập thì về trang chủ — `/login` vốn bị guard đá khi còn phiên,
  /// nên bấm "quay lại đăng nhập" sẽ bị đá về `/` sau một vòng vô nghĩa.
  void _leaveResetScreen() {
    final signedIn = ref.read(authStateProvider).value != null;
    if (signedIn) {
      context.go('/');
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Ép theme sáng: màn xác thực không nên đổi màu theo chế độ tối của hệ
    // thống — giống `AuthScreen`, và mọi màu hardcode dưới đây chỉ đúng trên
    // nền sáng.
    return Theme(
      data: AppTokens.light(),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 40,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: _done ? _doneView() : _formView(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formView() {
    if (_checking) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (_deadLink != null) {
      return _problemView();
    }

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Đặt mật khẩu mới',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _email == null
                ? 'Chọn mật khẩu mới cho tài khoản của bạn.'
                : 'Chọn mật khẩu mới cho $_email.',
            style: const TextStyle(fontSize: 14, color: _inkMuted),
          ),
          const SizedBox(height: 22),
          TextFormField(
            controller: _password,
            autofocus: true,
            obscureText: _obscure,
            // Cùng giới hạn 72 ký tự với ô xác nhận: chỉ giới hạn một ô thì
            // dán mật khẩu dài vào ô này khiến ô kia bị cắt, hai ô không bao
            // giờ khớp — user kẹt vĩnh viễn với lỗi "không khớp".
            inputFormatters: [LengthLimitingTextInputFormatter(72)],
            enabled: !_saving,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Mật khẩu mới',
              hintText: 'Tối thiểu 8 ký tự',
              prefixIcon: const Icon(Icons.lock_outline, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_off : Icons.visibility,
                  size: 19,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
              border: _border(),
              enabledBorder: _border(),
              focusedBorder: _border(borderBlue: true),
            ),
            validator: (value) {
              if ((value ?? '').isEmpty) return 'Nhập mật khẩu mới.';
              if (value!.length < 8) return 'Mật khẩu tối thiểu 8 ký tự.';
              return null;
            },
          ),
          const SizedBox(height: 13),
          TextFormField(
            controller: _confirm,
            obscureText: _obscure,
            enabled: !_saving,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            inputFormatters: [LengthLimitingTextInputFormatter(72)],
            decoration: InputDecoration(
              labelText: 'Xác nhận mật khẩu',
              prefixIcon: const Icon(Icons.lock_reset, size: 20),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
              border: _border(),
              enabledBorder: _border(),
              focusedBorder: _border(borderBlue: true),
            ),
            validator: (value) {
              if (value != _password.text) {
                return 'Hai mật khẩu không khớp.';
              }
              return null;
            },
          ),
          if (_problem != null) ...[
            const SizedBox(height: 13),
            _errorBox(_problem!),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: _brandBlue,
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            child: _saving
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Lưu mật khẩu mới',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(height: 11),
          // Đang đăng nhập thì ẩn nút này: `/login` bị guard đá về trang chủ,
          // nên "quay lại đăng nhập" chỉ là một cú bấm vô nghĩa. So với `null`
          // chứ không dùng `hasValue`: `hasValue` cũng đúng khi vừa đăng xuất,
          // lúc đó nút sẽ biến mất oan.
          if (ref.watch(authStateProvider).value == null)
            TextButton(
              onPressed: _saving ? null : _leaveResetScreen,
              child: const Text('← Quay lại đăng nhập'),
            ),
        ],
      ),
    );
  }

  Widget _problemView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('⚠️', textAlign: TextAlign.center, style: TextStyle(fontSize: 38)),
        const SizedBox(height: 12),
        Text(
          'Không dùng được link này',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          _deadLink!,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, height: 1.6, color: _inkMuted),
        ),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: _leaveResetScreen,
          style: FilledButton.styleFrom(
            backgroundColor: _brandBlue,
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          child: const Text('Đăng nhập lại và gửi link mới'),
        ),
        const SizedBox(height: 11),
        TextButton(
          onPressed: _leaveResetScreen,
          child: const Text('← Về trang đăng nhập'),
        ),
      ],
    );
  }

  Widget _doneView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('✅', textAlign: TextAlign.center, style: TextStyle(fontSize: 40)),
        const SizedBox(height: 12),
        const Text(
          'Đổi mật khẩu xong',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          _email == null
              ? 'Hãy đăng nhập bằng mật khẩu vừa đặt.'
              : 'Hãy đăng nhập lại bằng $_email và mật khẩu vừa đặt.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, height: 1.6, color: _inkMuted),
        ),
        const SizedBox(height: 22),
        FilledButton(
          // Đi thẳng `/login`: `_submit()` chắc chắn đã `signOut()` trước khi bật
          // `_done`, nên việc đọc `authStateProvider.value` của
          // `_leaveResetScreen()` chỉ tạo cửa sổ lỗi — `authStateChanges()`
          // chưa kịp emit `null` thì user bị đá về trang chủ thay vì tới
          // màn đăng nhập.
          onPressed: () => context.go('/login'),
          style: FilledButton.styleFrom(
            backgroundColor: _brandBlue,
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          child: const Text(
            'Đi đăng nhập',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _errorBox(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.errLight,
        borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: AppColors.errDark,
          fontSize: 12.5,
          height: 1.5,
        ),
      ),
    );
  }

  OutlineInputBorder _border({bool borderBlue = false}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(
        color: borderBlue ? _brandBlue : _line2,
        width: 1.5,
      ),
    );
  }
}