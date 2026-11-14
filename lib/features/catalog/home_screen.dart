// lib/features/catalog/home_screen.dart
// Trang chủ storefront — prototype §5.2 / CW.home.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../features/cart/cart_controller.dart';
import '../../models/catalog_item.dart';
import '../../models/category.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'catalog_providers.dart';
import 'widgets/product_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(activeCategoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: ListView(
        padding: const EdgeInsets.only(top: 15),
        children: [
          const _PromoBanner(
            minHeight: 196,
            padding: EdgeInsets.symmetric(horizontal: 30, vertical: 26),
            colors: [AppColors.brand600, Color(0xFF7C3AED)],
            badge: 'FLASH SALE 12 GIỜ',
            title: 'Giảm đến 40% linh kiện chính hãng',
            titleSize: 30,
            titleSpacing: -0.7,
            subtitle: 'iPhone 15 Pro Max giảm 3.000.000₫ · SSD WD SN850X còn '
                '1.899.000₫ · RAM Corsair DDR5 giảm 20%',
            subtitleSize: 15.5,
            subtitleSpacing: 6,
            subtitleMaxWidth: 620,
            emoji: '🔥',
            emojiSize: 104,
            emojiRight: 44,
            emojiBottom: -26,
          ),
          const SizedBox(height: 15),
          const _TrustRow(),
          const SizedBox(height: 22),
          const _AccountCallToAction(),
          const SizedBox(height: 26),
          ...categories.when(
            data: (list) => list.isEmpty
                ? const [
                    CatalogErrorBox(
                      title: 'Không tải được danh mục sản phẩm.',
                      detail: 'Cửa hàng chưa có danh mục nào.',
                      margin: EdgeInsets.symmetric(horizontal: 16),
                    ),
                  ]
                : [
                    for (final category in list) ...[
                      _CategoryRow(category: category),
                      const SizedBox(height: 26),
                    ],
                  ],
            loading: () => const [
              Padding(padding: EdgeInsets.all(32), child: AppLoadingState()),
            ],
            error: (e, _) => [
              CatalogErrorBox(
                title: 'Không tải được danh mục sản phẩm.',
                detail: '$e',
                margin: const EdgeInsets.symmetric(horizontal: 16),
                onRetry: () => ref.invalidate(categoriesProvider),
              ),
            ],
          ),
          const _PromoBanner(
            margin: EdgeInsets.only(top: 22),
            minHeight: 126,
            padding: EdgeInsets.all(17),
            colors: [AppColors.ink1, AppColors.ink2],
            badge: 'CAM KẾT CỬA HÀNG',
            title: 'Hoàn tiền 100% nếu sai cam kết',
            titleSize: 20,
            titleSpacing: -0.4,
            subtitle: 'Đền bằng tiền thật trong 24 giờ, không cần trả lại sản '
                'phẩm trước.',
            subtitleSize: 13.5,
            subtitleSpacing: 4,
            emoji: '🛡',
            emojiSize: 74,
            emojiRight: 11,
            emojiBottom: -16,
          ),
          const WebFooter(),
        ],
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({
    this.margin,
    required this.minHeight,
    required this.padding,
    required this.colors,
    required this.badge,
    required this.title,
    required this.titleSize,
    required this.titleSpacing,
    required this.subtitle,
    required this.subtitleSize,
    required this.subtitleSpacing,
    this.subtitleMaxWidth,
    required this.emoji,
    required this.emojiSize,
    required this.emojiRight,
    required this.emojiBottom,
  });

  final EdgeInsetsGeometry? margin;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final List<Color> colors;
  final String badge;
  final String title;
  final double titleSize;
  final double titleSpacing;
  final String subtitle;
  final double subtitleSize;
  final double subtitleSpacing;
  final double? subtitleMaxWidth;
  final String emoji;
  final double emojiSize;
  final double emojiRight;
  final double emojiBottom;

  @override
  Widget build(BuildContext context) {
    final subtitleText = Text(
      subtitle,
      style: TextStyle(
        color: const Color(0xFFE0E7FF),
        fontSize: subtitleSize,
        height: 1.5,
      ),
    );

    return Container(
      margin: margin,
      constraints: BoxConstraints(minHeight: minHeight),
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: titleSize,
                  fontWeight: FontWeight.w700,
                  letterSpacing: titleSpacing,
                ),
              ),
              SizedBox(height: subtitleSpacing),
              subtitleMaxWidth != null
                  ? ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: subtitleMaxWidth!),
                      child: subtitleText,
                    )
                  : subtitleText,
            ],
          ),
          Positioned(
            right: emojiRight,
            bottom: emojiBottom,
            child: Text(
              emoji,
              style: TextStyle(
                fontSize: emojiSize,
                color: Colors.white.withValues(alpha: 0.28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustRow extends StatelessWidget {
  const _TrustRow();

  @override
  Widget build(BuildContext context) {
    const badges = [
      ('✅', 'Chính hãng 100%', 'Tem bảo hành đầy đủ'),
      ('🚚', 'Giao trong 24h', 'Nội thành Hà Nội'),
      ('💵', 'COD', 'Thanh toán khi nhận hàng'),
      ('↩', 'Đổi trả 7 ngày', 'Không cần lý do'),
    ];

    return LayoutBuilder(
      builder: (_, constraints) {
        const spacing = 11.0;
        final columns = constraints.maxWidth < 1000 ? 2 : 4;
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final (icon, label, desc) in badges)
              SizedBox(
                width: itemWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(icon, style: const TextStyle(fontSize: 25)),
                      const SizedBox(height: 5),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        desc,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          color: AppColors.ink3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AccountCallToAction extends ConsumerWidget {
  const _AccountCallToAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authStateProvider).value != null) {
      return const SizedBox.shrink();
    }

    return CustomerCard(
      color: AppColors.brand50,
      borderColor: AppColors.line2,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chưa có tài khoản DHHShop?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink1,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Đăng nhập hoặc tạo tài khoản để theo dõi đơn hàng, lưu địa '
                  'chỉ giao hàng và nhận thông báo khi hàng về kho.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.ink3,
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 9,
            runSpacing: 9,
            children: [
              OutlinedButton(
                onPressed: () => context.push('/login'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ink1,
                  minimumSize: const Size(0, 40),
                  side: const BorderSide(color: AppColors.line2, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Đăng nhập', style: TextStyle(fontSize: 14)),
              ),
              FilledButton(
                onPressed: () => context.push('/login'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand600,
                  minimumSize: const Size(0, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Đăng ký miễn phí',
                    style: TextStyle(fontSize: 14)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryRow extends ConsumerWidget {
  const _CategoryRow({required this.category});

  final Category category;

  void _addToCart(BuildContext context, WidgetRef ref, CatalogItem item) {
    ref.read(cartProvider.notifier).add(item.product.id);
    AppFeedback.showSnackBar(
      context,
      'Đã thêm ${item.product.name} vào giỏ',
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showcase = ref.watch(
      categoryShowcaseProvider((categoryId: category.id, excludeId: null)),
    );
    final products = showcase.value ?? const <CatalogItem>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${category.icon ?? ''} ${category.name}'.trim(),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink1,
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  context.go('/category?cat=${Uri.encodeComponent(category.id)}'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.brand600,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'XEM TẤT CẢ →',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        if (showcase.hasError)
          _RowMessage('Không tải được ${category.name}.')
        else if (products.isEmpty && !showcase.isLoading)
          const _RowMessage('Danh mục này chưa có sản phẩm.')
        else
          LayoutBuilder(
            builder: (_, constraints) {
              final visible = constraints.maxWidth < 560 ? 2 : 5;
              final cardWidth =
                  (constraints.maxWidth - 13 * (visible - 1)) / visible;
              return SizedBox(
                height: 300,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 13),
                  itemBuilder: (_, index) {
                    final item = products[index];
                    return ProductCard(
                      item: item,
                      width: cardWidth < 160 ? 160 : cardWidth,
                      onTap: () => context.push(
                        '/product/${Uri.encodeComponent(item.product.id)}',
                      ),
                      onAddToCart: () => _addToCart(context, ref, item),
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}

class _RowMessage extends StatelessWidget {
  const _RowMessage(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      radius: AppTokens.radiusLarge,
      padding: const EdgeInsets.all(16),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13.5, color: AppColors.ink3),
      ),
    );
  }
}
