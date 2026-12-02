part of 'account_screen.dart';

class _MembershipProgressCard extends StatelessWidget {
  const _MembershipProgressCard({required this.loyalty});

  final CustomerLoyaltyProgress loyalty;

  @override
  Widget build(BuildContext context) {
    final tier = loyalty.currentTier;
    final nextTier = loyalty.nextSpendTier;
    final progressPct = (loyalty.bracketProgress * 100).round();
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    final milestones = [
      ('Khách Mới', '0₫', true),
      ('Thành Viên', '1 đơn', loyalty.totalOrders > 0),
      ('Hạng Bạc', '5.000.000₫', loyalty.validSpent >= 5000000),
      ('Hạng Vàng', '20.000.000₫', loyalty.validSpent >= 20000000),
      ('VIP Kim Cương', '50.000.000₫', loyalty.validSpent >= 50000000),
    ];

    return CustomerCard(
      key: const ValueKey('account-membership-card'),
      padding: EdgeInsets.all(isMobile ? 16 : 22),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                size: 20,
                color: AppColors.flame,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Đặc Quyền Hạng Thành Viên',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              TextButton.icon(
                key: const ValueKey('account-tier-benefits-btn'),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => _TierBenefitsDialog(loyalty: loyalty),
                ),
                icon: const Icon(Icons.info_outline, size: 16),
                label: const Text('Quyền lợi'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  backgroundColor: AppColors.surfaceLow,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Rich Dark-Navy #001453 -> #1E40AF VIP Card
          Container(
            padding: EdgeInsets.all(isMobile ? 16 : 22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.onPrimaryFixed,
                  AppColors.navyPrimary,
                  AppColors.brand700,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2B001453),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBBF24),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            tier.badgeIcon,
                            color: AppColors.onPrimaryFixed,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'HẠNG THÀNH VIÊN HIỆN TẠI',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                  color: Color(0xFFFDE68A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tier.label,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: isMobile
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Mã thẻ điện tử:',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFFA8B8FF),
                          ),
                        ),
                        Text(
                          'DHH-${tier.name.toUpperCase()}-2026',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 420;
                      final stats = [
                        (
                          'Tổng chi tiêu hợp lệ',
                          formatPrice(loyalty.validSpent),
                          const Color(0xFFFBBF24),
                        ),
                        (
                          'Đơn hợp lệ',
                          '${loyalty.validOrders} đơn',
                          Colors.white,
                        ),
                        (
                          'Chiết khấu hạng',
                          tier.discountPercent > 0
                              ? 'Giảm ${tier.formattedDiscountPercent}'
                              : 'Cơ bản',
                          const Color(0xFF6EE7B7),
                        ),
                      ];
                      if (cols) {
                        return Row(
                          children: [
                            for (final (k, v, c) in stats)
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      k,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFFA8B8FF),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      v,
                                      style: TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w900,
                                        color: c,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      }
                      return Wrap(
                        spacing: 18,
                        runSpacing: 10,
                        children: [
                          for (final (k, v, c) in stats)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  k,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFA8B8FF),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  v,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: c,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Lộ Trình Nâng Hạng Tích Lũy',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Text(
                nextTier != null
                    ? '$progressPct% lên ${nextTier.label}'
                    : 'Đã đạt mức tối đa 100%',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.flame,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              key: const ValueKey('account-tier-progress-bar'),
              value: loyalty.bracketProgress,
              minHeight: 10,
              backgroundColor: AppColors.surfaceHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                nextTier?.color ?? AppColors.flame,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < milestones.length; i++)
                _MilestoneBadge(
                  title: milestones[i].$1,
                  target: milestones[i].$2,
                  reached: milestones[i].$3,
                  isVipMilestone: i == milestones.length - 1,
                ),
            ],
          ),
          const SizedBox(height: 16),
          CustomerBanner(
            bgColor: AppColors.surfaceLow,
            borderColor: AppColors.surfaceHigh,
            padding: const EdgeInsets.all(14),
            radius: 12,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  nextTier != null
                      ? Icons.trending_up_rounded
                      : Icons.emoji_events_rounded,
                  size: 19,
                  color: nextTier != null
                      ? AppColors.amberWarn
                      : AppColors.navyPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    loyalty.progressCalloutText,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Đặc Quyền Dành Riêng Cho ${tier.label} Đang Kích Hoạt',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 560;
              final perk1 = _PerkTile(
                icon: Icons.percent_rounded,
                iconBg: AppColors.primaryFixed,
                iconFg: AppColors.navyPrimary,
                title: tier.discountPercent > 0
                    ? 'Chiết khấu trực tiếp ${tier.formattedDiscountPercent}'
                    : 'Tích luỹ nâng hạng tự động',
                subtitle: tier.discountPercent > 0
                    ? 'Giảm tối đa ${formatPrice(tier.maxDiscountAmount)} trên mọi đơn hàng điện tử & phụ kiện.'
                    : 'Đặt đơn hàng đầu tiên để mở khoá ưu đãi Thành Viên giảm 0.5%.',
              );
              final perk2 = _PerkTile(
                icon: Icons.bolt_rounded,
                iconBg: AppColors.flameSoft,
                iconFg: AppColors.flame,
                title: tier.freeShipThreshold == 0
                    ? 'Freeship Hoả Tốc Mọi Đơn'
                    : 'Miễn phí vận chuyển',
                subtitle: tier.freeShipThreshold == 0
                    ? 'Miễn phí giao hàng toàn quốc không giới hạn giá trị đơn.'
                    : 'Miễn phí vận chuyển cho đơn từ ${formatPrice(tier.freeShipThreshold)}.',
              );
              if (twoCols) {
                return Row(
                  children: [
                    Expanded(child: perk1),
                    const SizedBox(width: 12),
                    Expanded(child: perk2),
                  ],
                );
              }
              return Column(
                children: [
                  perk1,
                  const SizedBox(height: 10),
                  perk2,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MilestoneBadge extends StatelessWidget {
  const _MilestoneBadge({
    required this.title,
    required this.target,
    required this.reached,
    this.isVipMilestone = false,
  });

  final String title;
  final String target;
  final bool reached;
  final bool isVipMilestone;

  @override
  Widget build(BuildContext context) {
    final bgColor = reached
        ? (isVipMilestone ? const Color(0xFFFBBF24) : AppColors.emerald)
        : AppColors.surfaceContainer;
    final fgColor = reached
        ? (isVipMilestone ? AppColors.onPrimaryFixed : Colors.white)
        : AppColors.outline;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isVipMilestone
                ? Icons.star_rounded
                : (reached ? Icons.check_rounded : Icons.circle_outlined),
            size: 16,
            color: fgColor,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          title,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: reached ? FontWeight.w800 : FontWeight.w600,
            color: reached
                ? (isVipMilestone ? AppColors.flame : AppColors.onSurface)
                : AppColors.onSurfaceVariant,
          ),
        ),
        Text(
          target,
          style: TextStyle(
            fontSize: 10.5,
            color: reached && isVipMilestone
                ? AppColors.flame
                : AppColors.outline,
            fontWeight: reached ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}

class _PerkTile extends StatelessWidget {
  const _PerkTile({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceHigh),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: iconFg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.onSurfaceVariant,
                    height: 1.35,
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

class _SupportInfoCard extends StatelessWidget {
  const _SupportInfoCard({required this.storeSettings});

  final StoreSettings? storeSettings;

  @override
  Widget build(BuildContext context) {
    final hotline = (storeSettings?.phone.isNotEmpty ?? false)
        ? storeSettings!.phone
        : '1900 6868';
    final hours = (storeSettings?.openingHours.isNotEmpty ?? false)
        ? storeSettings!.openingHours
        : '08:00 - 21:30 (Tất cả các ngày)';

    return CustomerCard(
      padding: const EdgeInsets.all(20),
      radius: 16,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 14,
        runSpacing: 12,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.flameSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.support_agent_outlined,
                  color: AppColors.flame,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hotline Hỗ Trợ VIP: $hotline',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Thời gian phục vụ: $hours',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => context.go('/info/warranty'),
                icon: const Icon(Icons.verified_user_outlined, size: 16),
                label: const Text('Chính sách bảo hành'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  side: const BorderSide(color: AppColors.primaryFixed),
                  backgroundColor: AppColors.surfaceLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/orders'),
                icon: const Icon(Icons.receipt_long_outlined, size: 16),
                label: const Text('Lịch sử đơn hàng'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.onSurface,
                  side: const BorderSide(color: AppColors.line2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
