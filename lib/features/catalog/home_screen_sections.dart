part of 'home_screen.dart';

class _TrustRow extends StatelessWidget {
  const _TrustRow();

  @override
  Widget build(BuildContext context) {
    const badges = [
      (
        Icons.verified_outlined,
        AppColors.surfaceContainer,
        AppColors.navyPrimary,
        'Chính hãng 100%',
        'Cam kết hoàn tiền 200%',
      ),
      (
        Icons.local_shipping_outlined,
        AppColors.flameSoft,
        AppColors.flame,
        'Giao trong 24h',
        'Miễn phí hội viên VIP',
      ),
      (
        Icons.payments_outlined,
        AppColors.surfaceContainer,
        AppColors.navyPrimary,
        'COD',
        'Thanh toán khi nhận hàng',
      ),
      (
        Icons.sync_rounded,
        AppColors.flameSoft,
        AppColors.flame,
        'Đổi trả 7 ngày',
        '1 đổi 1 tận nơi linh hoạt',
      ),
    ];

    return LayoutBuilder(
      builder: (_, constraints) {
        final isDesktop = constraints.maxWidth >= 900;
        if (isDesktop) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
              boxShadow: AppTokens.cardShadows,
            ),
            child: Row(
              children: [
                for (var i = 0; i < badges.length; i++) ...[
                  if (i > 0)
                    Container(
                      width: 1,
                      height: 38,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: AppColors.line,
                    ),
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: badges[i].$2,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            badges[i].$1,
                            size: 20,
                            color: badges[i].$3,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                badges[i].$4,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                badges[i].$5,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.flame,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        final isCompact = constraints.maxWidth < 600;
        final spacing = isCompact ? 8.0 : 10.0;
        final itemWidth = (constraints.maxWidth - spacing) / 2;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final (icon, iconBg, iconFg, label, desc) in badges)
              SizedBox(
                width: itemWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: AppTokens.cardShadows,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 9 : 12,
                    vertical: isCompact ? 9 : 11,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: isCompact ? 32 : 36,
                        height: isCompact ? 32 : 36,
                        decoration: BoxDecoration(
                          color: iconBg,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          icon,
                          size: isCompact ? 17 : 19,
                          color: iconFg,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isCompact ? 12 : 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              desc,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isCompact ? 10 : 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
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
    final user = ref.watch(authStateProvider).value;
    if (user == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: CustomerCard(
          color: AppColors.surfaceLow,
          borderColor: AppColors.surfaceHigh,
          radius: AppTokens.radiusLarge,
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
                        color: AppColors.onSurface,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Đăng nhập hoặc tạo tài khoản để theo dõi đơn hàng, lưu địa '
                      'chỉ giao hàng và nhận ưu đãi hạng thành viên VIP.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: AppColors.onSurfaceVariant,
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
                      foregroundColor: AppColors.navyPrimary,
                      backgroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      side: const BorderSide(
                        color: AppColors.outlineVariant,
                        width: 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    child: const Text(
                      'Đăng nhập',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => context.push('/login'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navyPrimary,
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    child: const Text(
                      'Đăng ký miễn phí',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final profile = ref.watch(userProfileProvider(user.uid)).value;
    final loyalty = ref.watch(currentCustomerLoyaltyProvider);
    final tier = loyalty.currentTier;
    final displayName = (profile?.displayName.trim().isNotEmpty == true)
        ? profile!.displayName.trim()
        : (user.email ?? 'Khách hàng DHHShop');

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.onPrimaryFixed,
              AppColors.onSurface,
              AppColors.brand800,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTokens.cardShadows,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.flameBright,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(tier.badgeIcon, size: 13, color: Colors.white),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                tier.label.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'Xin chào, $displayName',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${loyalty.totalOrders} đơn hàng · Chi tiêu tích lũy '
                    '${formatPrice(loyalty.validSpent)} · ${tier.benefitSummary}',
                    style: const TextStyle(
                      color: Color(0xFFDDE1FF),
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => context.push('/account'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.navyPrimary,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.workspace_premium_outlined, size: 17),
              label: const Text(
                'Đặc quyền VIP',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends ConsumerStatefulWidget {
  const _CategoryRow({required this.category});

  final Category category;

  @override
  ConsumerState<_CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends ConsumerState<_CategoryRow> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _addToCart(BuildContext context, CatalogItem item) {
    ref.read(cartProvider.notifier).add(item.product.id);
    AppFeedback.showSnackBar(
      context,
      'Đã thêm ${item.product.name} vào giỏ',
      duration: const Duration(seconds: 2),
    );
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    final target = (_scrollController.offset + delta).clamp(0.0, maxExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final showcase = ref.watch(
      categoryShowcaseProvider((categoryId: category.id, excludeId: null)),
    );
    final products = showcase.value ?? const <CatalogItem>[];
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 18),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 22,
                decoration: BoxDecoration(
                  color: AppColors.flame,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${category.icon ?? ''} ${category.name}'.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isMobile ? 16 : 18.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => context
                    .go('/category?cat=${Uri.encodeComponent(category.id)}'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'XEM TẤT CẢ →',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (showcase.hasError)
            _RowMessage('Không tải được ${category.name}.')
          else if (products.isEmpty && !showcase.isLoading)
            const _RowMessage('Danh mục này chưa có sản phẩm.')
          else if (products.isEmpty && showcase.isLoading)
            const SizedBox(
              height: 220,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 560;
                final visible = narrow ? 2 : (constraints.maxWidth >= 980 ? 5 : 4);
                final spacing = narrow ? 10.0 : 13.0;
                final cardWidth =
                    (constraints.maxWidth - spacing * (visible - 1)) / visible;
                final effectiveCardWidth = cardWidth < 160 ? 160.0 : cardWidth;
                final scrollStep = (effectiveCardWidth + spacing) * 2;
                return SizedBox(
                  height: narrow ? 286 : 312,
                  child: Stack(
                    children: [
                      ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(
                          dragDevices: const {
                            PointerDeviceKind.touch,
                            PointerDeviceKind.mouse,
                            PointerDeviceKind.trackpad,
                          },
                        ),
                        child: ListView.separated(
                          controller: _scrollController,
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          itemCount: products.length,
                          separatorBuilder: (_, __) => SizedBox(width: spacing),
                          itemBuilder: (_, index) {
                            final item = products[index];
                            return ProductCard(
                              item: item,
                              width: effectiveCardWidth,
                              onTap: () => context.push(
                                '/product/${Uri.encodeComponent(item.product.id)}',
                              ),
                              onAddToCart: () => _addToCart(context, item),
                            );
                          },
                        ),
                      ),
                      Positioned(
                        left: 4,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: _CarouselNavButton(
                            icon: Icons.chevron_left_rounded,
                            tooltip: 'Trước',
                            onPressed: () => _scrollBy(-scrollStep),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: _CarouselNavButton(
                            icon: Icons.chevron_right_rounded,
                            tooltip: 'Tiếp',
                            onPressed: () => _scrollBy(scrollStep),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _CarouselNavButton extends StatelessWidget {
  const _CarouselNavButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.96),
      elevation: 3,
      shadowColor: Colors.black26,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.line),
      ),
      child: SizedBox(
        width: 36,
        height: 36,
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 22, color: AppColors.navyPrimary),
        ),
      ),
    );
  }
}

class _RowMessage extends StatelessWidget {
  const _RowMessage(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13.5, color: AppColors.onSurfaceVariant),
      ),
    );
  }
}

class _StoreCommitmentBanner extends StatelessWidget {
  const _StoreCommitmentBanner({required this.isMobile});

  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: isMobile ? 4 : 8),
      padding: EdgeInsets.all(isMobile ? 16 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.onSurface, AppColors.inverseSurface],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: isMobile ? 42 : 50,
            height: isMobile ? 42 : 50,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.verified_user_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.flame,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'CAM KẾT CỬA HÀNG',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Hoàn tiền 100% nếu sai cam kết',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isMobile ? 16 : 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Đền bằng tiền thật trong 24 giờ, không cần trả lại sản phẩm trước.',
                  style: TextStyle(
                    color: AppColors.inverseOnSurface,
                    fontSize: isMobile ? 12 : 13.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
