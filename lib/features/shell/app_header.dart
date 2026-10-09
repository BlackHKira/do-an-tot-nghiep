// lib/features/shell/app_header.dart
// Header mobile + web của storefront (prototype §3.1, §12.5).
// Mobile: nền brand đậm, 3 gạch mở drawer · logo · đăng nhập/đăng ký · giỏ badge.
// Web: topbar mảnh (thông tin cửa hàng) + header trắng (logo · tìm kiếm · tài
// khoản · giỏ badge). Số tài khoản ngân hàng KHÔNG hiện ở đây (chỉ màn QR —
// nguyên tắc "ba điểm giao diện" prototype §10).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../cart/cart_controller.dart';

class MobileAppHeader extends ConsumerWidget {
  const MobileAppHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final cartCount = ref.watch(cartCountProvider);

    return Container(
      color: AppColors.brand700,
      child: SafeArea(
        child: SizedBox(
          height: AppTokens.minTapTarget,
          child: Row(
            children: [
              Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white),
                  tooltip: 'Danh mục sản phẩm',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
              const Expanded(
                child: Text(
                  'DHHShop',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (user == null)
                TextButton(
                  onPressed: () => context.push('/login'),
                  child: const Text(
                    'Đăng nhập / Đăng ký',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(Icons.person_outline, color: Colors.white),
                  tooltip: 'Tài khoản',
                  onPressed: () => context.push('/account'),
                ),
              _CartButton(count: cartCount),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class WebTopBar extends StatelessWidget {
  const WebTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.brand800,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
      child: const Row(
        children: [
          Icon(Icons.storefront_outlined, color: Colors.white70, size: 16),
          SizedBox(width: 8),
          Text(
            'DHHShop — cửa hàng đồ điện tử · Giao trong 24h · COD & VietQR',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          Spacer(),
          Text(
            'Hotline: 1900 0000',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class WebHeader extends ConsumerWidget {
  const WebHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final cartCount = ref.watch(cartCountProvider);

    return Container(
      color: AppColors.brand600,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.devices, color: Colors.white),
            label: const Text(
              'DHHShop',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: _WebSearchField(),
          ),
          const SizedBox(width: 16),
          if (user == null)
            TextButton.icon(
              onPressed: () => context.push('/login'),
              icon: const Icon(Icons.person_outline, color: Colors.white),
              label: const Text('Đăng nhập / Đăng ký',
                  style: TextStyle(color: Colors.white)),
            )
          else
            TextButton.icon(
              onPressed: () => context.push('/account'),
              icon: const Icon(Icons.person_outline, color: Colors.white),
              label: const Text('Tài khoản',
                  style: TextStyle(color: Colors.white)),
            ),
          const SizedBox(width: 8),
          _CartButton(count: cartCount),
        ],
      ),
    );
  }
}

class _WebSearchField extends StatefulWidget {
  @override
  State<_WebSearchField> createState() => _WebSearchFieldState();
}

class _WebSearchFieldState extends State<_WebSearchField> {
  final _controller = TextEditingController();

  void _submit() {
    final query = _controller.text.trim();
    context.push('/category?q=${Uri.encodeComponent(query)}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 560),
      child: TextField(
        controller: _controller,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          hintText: 'Tìm điện thoại, laptop, phụ kiện...',
          prefixIcon: const Icon(Icons.search, color: AppColors.ink3),
          suffixIcon: IconButton(
            icon: const Icon(Icons.search, color: AppColors.brand600),
            onPressed: _submit,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

/// Nút giỏ hàng kèm badge số lượng — dùng chung mobile và web.
class _CartButton extends StatelessWidget {
  const _CartButton({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white),
          tooltip: 'Giỏ hàng',
          onPressed: () => context.push('/cart'),
        ),
        if (count > 0)
          Positioned(
            right: 0,
            top: 4,
            child: Container(
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(minWidth: 18),
              decoration: const BoxDecoration(
                color: AppColors.err,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$count',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
