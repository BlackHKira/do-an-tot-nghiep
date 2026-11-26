// lib/features/catalog/home_screen.dart
// Trang chủ storefront — Stitch Tech Commerce Minimal (UC-05).

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../features/cart/cart_controller.dart';
import '../../models/catalog_item.dart';
import '../../models/category.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'catalog_providers.dart';
import 'trade_in_estimator.dart';
import 'widgets/product_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(activeCategoriesProvider);
    final screenW = MediaQuery.sizeOf(context).width;
    final isMobile = screenW < 600;
    final isDesktop = screenW >= 900;
    final hPad = isMobile ? 14.0 : 24.0;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(
        padding: EdgeInsets.only(top: isMobile ? 12 : 18),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HeroMosaic(isMobile: isMobile, isDesktop: isDesktop),
                    SizedBox(height: isMobile ? 12 : 16),
                    const _TrustRow(),
                    SizedBox(height: isMobile ? 14 : 20),
                    const _AccountCallToAction(),
                    ...categories.when(
                      data: (list) => list.isEmpty
                          ? const [
                              CatalogErrorBox(
                                title: 'Không tải được danh mục sản phẩm.',
                                detail: 'Cửa hàng chưa có danh mục nào.',
                              ),
                            ]
                          : [
                              for (final category in list) ...[
                                _CategoryRow(category: category),
                                SizedBox(height: isMobile ? 16 : 22),
                              ],
                            ],
                      loading: () => const [
                        Padding(
                          padding: EdgeInsets.all(32),
                          child: AppLoadingState(),
                        ),
                      ],
                      error: (e, _) => [
                        CatalogErrorBox(
                          title: 'Không tải được danh mục sản phẩm.',
                          detail: '$e',
                          onRetry: () => ref.invalidate(categoriesProvider),
                        ),
                      ],
                    ),
                    _StoreCommitmentBanner(isMobile: isMobile),
                    SizedBox(height: isMobile ? 12 : 18),
                  ],
                ),
              ),
            ),
          ),
          const WebFooter(),
        ],
      ),
    );
  }
}

class _HeroMosaic extends ConsumerWidget {
  const _HeroMosaic({required this.isMobile, required this.isDesktop});

  final bool isMobile;
  final bool isDesktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeQuote = ref.watch(activeTradeInQuoteProvider);
    final mainHero = _MainFlashHero(isMobile: isMobile, isDesktop: isDesktop);
    final tradeInCard = _SidePromoCard(
      compact: isMobile,
      backgroundColor: AppColors.card,
      borderColor: activeQuote != null ? AppColors.emerald : AppColors.line,
      badge: activeQuote != null ? 'PHIẾU THU CŨ ${activeQuote.quoteCode}' : 'DỊCH VỤ ĐẶC QUYỀN',
      badgeBg: activeQuote != null ? AppColors.emeraldBg : AppColors.surfaceContainer,
      badgeFg: activeQuote != null ? AppColors.emerald : AppColors.navyPrimary,
      icon: Icons.autorenew_rounded,
      iconBg: AppColors.flameSoft,
      iconFg: AppColors.flame,
      title: activeQuote != null
          ? 'Thu cũ: ${activeQuote.device.name}'
          : 'Thu cũ đổi mới',
      highlight: activeQuote != null
          ? 'Tổng thu & trợ giá: ${formatPrice(activeQuote.totalCredit)}'
          : 'Trợ giá đến 2.500.000₫',
      subtitle: activeQuote != null
          ? '${activeQuote.selectedStorage.label} · ${activeQuote.condition.shortLabel} · Thu máy tại nhà'
          : 'Thủ tục 5 phút · Định giá chuẩn xác tại nhà',
      actionLabel: activeQuote != null ? 'Xem / Đổi máy cũ' : 'Định giá máy ngay',
      metaLabel: 'Hơn 12.000 khách tham gia',
      onTap: () => showTradeInEstimatorDialog(context, ref),
    );
    final qrCard = _SidePromoCard(
      compact: isMobile,
      backgroundColor: AppColors.surfaceContainer,
      borderColor: AppColors.primaryFixed,
      badge: 'VIETQR EMVCO',
      badgeBg: AppColors.navyPrimary,
      badgeFg: Colors.white,
      icon: Icons.qr_code_2_rounded,
      iconBg: Colors.white,
      iconFg: AppColors.navyPrimary,
      title: 'Quét mã liền tay',
      highlight: 'Giảm ngay 100.000₫',
      subtitle: 'Áp dụng trực tiếp mọi ứng dụng ngân hàng & ví số',
      actionLabel: 'Áp dụng ở giỏ hàng',
      codeChip: 'CODE: VQR2026',
      onTap: () => context.go('/cart'),
      onCodeTap: () {
        Clipboard.setData(const ClipboardData(text: 'VQR2026'));
        AppFeedback.showSnackBar(
          context,
          'Đã sao chép mã VQR2026',
          duration: const Duration(seconds: 2),
        );
      },
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 8, child: mainHero),
          const SizedBox(width: 16),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tradeInCard,
                const SizedBox(height: 14),
                qrCard,
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        mainHero,
        if (!isMobile) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: tradeInCard),
              const SizedBox(width: 12),
              Expanded(child: qrCard),
            ],
          ),
        ] else ...[
          const SizedBox(height: 10),
          tradeInCard,
          const SizedBox(height: 8),
          qrCard,
        ],
      ],
    );
  }
}

class _MainFlashHero extends StatelessWidget {
  const _MainFlashHero({required this.isMobile, required this.isDesktop});

  final bool isMobile;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final rem = endOfDay.difference(now);
    final hours = rem.inHours.clamp(0, 23).toString().padLeft(2, '0');
    final mins = (rem.inMinutes % 60).clamp(0, 59).toString().padLeft(2, '0');
    final secs = (rem.inSeconds % 60).clamp(0, 59).toString().padLeft(2, '0');

    return Container(
      constraints: BoxConstraints(minHeight: isMobile ? 150 : 326),
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 28,
        vertical: isMobile ? 16 : 24,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.navyPrimary,
            AppColors.brand700,
            Color(0xFF4338CA),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTokens.cardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.flame,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt_rounded, size: 13, color: Colors.white),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'FLASH SALE 12 GIỜ',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isMobile)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      child: const Text(
                        'CÔNG NGHỆ ĐỈNH CAO 2026',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: isMobile ? 10 : 14),
              Text(
                'LỄ HỘI CÔNG NGHỆ 2026',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isMobile ? 20 : 32,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  letterSpacing: -0.6,
                ),
              ),
              SizedBox(height: isMobile ? 5 : 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Text(
                  'Giảm đến 40% linh kiện chính hãng · Hàng trăm siêu phẩm Flagship sẵn kho',
                  style: TextStyle(
                    color: const Color(0xFFE0E7FF),
                    fontSize: isMobile ? 12.5 : 15,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
              SizedBox(height: isMobile ? 12 : 18),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 10 : 12,
                      vertical: isMobile ? 6 : 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 15,
                          color: Colors.white,
                        ),
                        const Text(
                          'KẾT THÚC TRONG:',
                          style: TextStyle(
                            color: Color(0xFFE0E7FF),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        _TimeTile(hours),
                        const Text(
                          ':',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        _TimeTile(mins),
                        const Text(
                          ':',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        _TimeTile(secs),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.go('/category'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.flame,
                      foregroundColor: Colors.white,
                      minimumSize: Size(0, isMobile ? 38 : 44),
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 14 : 18,
                        vertical: isMobile ? 8 : 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.shopping_cart_outlined, size: 17),
                    label: Text(
                      'Khám phá ưu đãi ngay',
                      style: TextStyle(
                        fontSize: isMobile ? 12.5 : 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (isDesktop) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _HeroMiniTile(
                    icon: Icons.smartphone_rounded,
                    title: 'Galaxy S25 Ultra',
                    subtitle: 'Chỉ từ 28.990.000₫',
                    onTap: () => context.go('/category?q=Galaxy'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HeroMiniTile(
                    icon: Icons.laptop_mac_rounded,
                    title: 'MacBook Pro M4',
                    subtitle: 'Trợ giá 3.500.000₫',
                    onTap: () => context.go('/category?q=MacBook'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HeroMiniTile(
                    icon: Icons.headphones_rounded,
                    title: 'Sony WH-1000XM5',
                    subtitle: 'Giảm sốc 30%',
                    onTap: () => context.go('/category?q=Sony'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile(this.value);

  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        value,
        style: const TextStyle(
          color: AppColors.navyPrimary,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _HeroMiniTile extends StatelessWidget {
  const _HeroMiniTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: Colors.white),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFE0E7FF),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidePromoCard extends StatelessWidget {
  const _SidePromoCard({
    required this.compact,
    required this.backgroundColor,
    required this.borderColor,
    required this.badge,
    required this.badgeBg,
    required this.badgeFg,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.highlight,
    required this.subtitle,
    required this.actionLabel,
    required this.onTap,
    this.metaLabel,
    this.codeChip,
    this.onCodeTap,
  });

  final bool compact;
  final Color backgroundColor;
  final Color borderColor;
  final String badge;
  final Color badgeBg;
  final Color badgeFg;
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String highlight;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onTap;
  final String? metaLabel;
  final String? codeChip;
  final VoidCallback? onCodeTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(compact ? 12 : 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: AppTokens.cardShadows,
          ),
          child: compact
              ? Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, size: 20, color: iconFg),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  badge,
                                  style: TextStyle(
                                    color: badgeFg,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            highlight,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.flame,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (codeChip != null)
                      InkWell(
                        onTap: onCodeTap ?? onTap,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.primaryFixed),
                          ),
                          child: Text(
                            codeChip!,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ),
                      )
                    else
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: AppColors.navyPrimary,
                      ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  badge,
                                  style: TextStyle(
                                    color: badgeFg,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                highlight,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.flame,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: iconBg,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(icon, size: 22, color: iconFg),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                actionLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navyPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: AppColors.navyPrimary,
                            ),
                          ],
                        ),
                        if (codeChip != null)
                          InkWell(
                            onTap: onCodeTap ?? onTap,
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.primaryFixed,
                                ),
                              ),
                              child: Text(
                                codeChip!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navyPrimary,
                                ),
                              ),
                            ),
                          )
                        else if (metaLabel != null)
                          Text(
                            metaLabel!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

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
