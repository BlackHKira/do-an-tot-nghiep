import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/customer_tier.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../models/order.dart';
import '../../../models/user_profile.dart';
import '../../../repositories/admin_repository.dart';
import '../../account/account_screen.dart'
    show SavedAddress, userAddressesProvider;
import 'admin_ui_helpers.dart';

class AdminUserOrderStats {
  const AdminUserOrderStats({
    this.totalOrders = 0,
    this.completedOrders = 0,
    this.canceledOrders = 0,
    this.vatOrdersCount = 0,
    this.validSpent = 0,
    this.orders = const [],
  });

  final int totalOrders;
  final int completedOrders;
  final int canceledOrders;
  final int vatOrdersCount;
  final num validSpent;
  final List<Order> orders;

  CustomerTier effectiveTierFor(UserProfile user) {
    return CustomerTier.fromStats(
      validSpent: validSpent,
      totalOrders: totalOrders,
      tierOverride: user.tierOverride,
    );
  }

  double get completionRate =>
      totalOrders == 0 ? 0 : (completedOrders / totalOrders) * 100;

  double get cancelRate =>
      totalOrders == 0 ? 0 : (canceledOrders / totalOrders) * 100;

  num get averageOrderValue {
    final validCount = orders
        .where((o) =>
            o.status != OrderStatus.canceled &&
            o.paymentStatus != PaymentStatus.refunded)
        .length;
    return validCount == 0 ? 0 : validSpent / validCount;
  }

  static Map<String, AdminUserOrderStats> buildMap(List<Order> allOrders) {
    final grouped = <String, List<Order>>{};
    for (final order in allOrders) {
      grouped.putIfAbsent(order.userId, () => []).add(order);
    }
    return grouped.map((uid, list) {
      final sorted = [...list]
        ..sort((a, b) {
          final da = a.createdAt;
          final db = b.createdAt;
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return db.compareTo(da);
        });
      int completed = 0, canceled = 0, vatCount = 0;
      num validSpent = 0;
      for (final o in sorted) {
        if (o.status == OrderStatus.delivered ||
            o.status == OrderStatus.completed) {
          completed++;
        }
        if (o.status == OrderStatus.canceled) {
          canceled++;
        } else if (o.paymentStatus != PaymentStatus.refunded) {
          validSpent += o.total;
        }
        if (o.invoiceInfo?.required == true) vatCount++;
      }
      return MapEntry(
        uid,
        AdminUserOrderStats(
          totalOrders: sorted.length,
          completedOrders: completed,
          canceledOrders: canceled,
          vatOrdersCount: vatCount,
          validSpent: validSpent,
          orders: sorted,
        ),
      );
    });
  }
}

class AdminCustomer360Dialog extends ConsumerWidget {
  const AdminCustomer360Dialog({
    super.key,
    required this.user,
    required this.stats,
  });

  final UserProfile user;
  final AdminUserOrderStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(userAddressesProvider(user.uid));
    final effTier = stats.effectiveTierFor(user);
    final highCancelRisk = stats.totalOrders >= 2 && stats.cancelRate >= 40;
    final loyalty = CustomerLoyaltyProgress.fromOrders(
      stats.orders,
      tierOverride: user.tierOverride,
    );
    final initial = user.displayName.isNotEmpty
        ? user.displayName[0].toUpperCase()
        : (user.email.isNotEmpty ? user.email[0].toUpperCase() : 'U');

    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 640;
    final availW = (screenSize.width - (isMobile ? 24.0 : 80.0) - 48.0)
        .clamp(200.0, 740.0);
    final kpiItemW = availW > 540
        ? (availW - 31) / 4
        : (availW - 11) / 2;

    return AlertDialog(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      insetPadding: adminDialogInsetPadding(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: isMobile
          ? const EdgeInsets.fromLTRB(16, 14, 10, 10)
          : const EdgeInsets.fromLTRB(22, 18, 16, 12),
      title: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.navyPrimary, AppColors.tertiaryContainer],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      user.displayName.isNotEmpty
                          ? user.displayName
                          : user.email.split('@').first,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppColors.onSurface,
                      ),
                    ),
                    adminPillBadge(
                      effTier.label,
                      fg: effTier.color,
                      bg: effTier.bgColor,
                      borderColor: effTier.borderColor,
                      radius: 999,
                    ),
                    if (highCancelRisk)
                      adminPillBadge(
                        '⚠ Tỉ lệ huỷ cao',
                        fg: AppColors.crimson,
                        bg: AppColors.crimsonBg,
                        borderColor: Colors.transparent,
                        fontSize: 11,
                        radius: 999,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${user.email}${user.phone.isNotEmpty ? ' • ${user.phone}' : ''} • UID: ${user.uid}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Đóng',
          ),
        ],
      ),
      content: adminDialogBody(
        maxWidth: availW,
        maxHeight: screenSize.height * 0.74,
        child: SizedBox(
          width: availW,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final kpi in [
                    (
                      'TỔNG CHI TIÊU',
                      formatPrice(stats.validSpent),
                      '${stats.vatOrdersCount} đơn yêu cầu VAT',
                      AppColors.flame,
                      AppColors.flameSoft.withValues(alpha: 0.45),
                    ),
                    (
                      'AOV (TRUNG BÌNH / ĐƠN)',
                      formatPrice(stats.averageOrderValue),
                      'Giá trị đơn hợp lệ',
                      AppColors.navyPrimary,
                      AppColors.surfaceLow,
                    ),
                    (
                      'TỔNG ĐƠN HÀNG',
                      '${stats.totalOrders} đơn',
                      '${stats.completedOrders} xong • ${stats.canceledOrders} huỷ',
                      AppColors.emerald,
                      AppColors.emeraldBg,
                    ),
                    (
                      'TỶ LỆ HOÀN THÀNH',
                      '${stats.completionRate.toStringAsFixed(0)}%',
                      'Huỷ: ${stats.cancelRate.toStringAsFixed(0)}%',
                      highCancelRisk ? AppColors.crimson : AppColors.navyPrimary,
                      highCancelRisk
                          ? AppColors.crimsonBg
                          : AppColors.surfaceLow,
                    ),
                  ])
                    _MiniKpi(
                      width: kpiItemW,
                      label: kpi.$1,
                      value: kpi.$2,
                      sub: kpi.$3,
                      color: kpi.$4,
                      bgColor: kpi.$5,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _TierOverrideCard(user: user, loyalty: loyalty),
              const SizedBox(height: 18),
              const Text(
                'Sổ địa chỉ nhận hàng đã lưu',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              addressesAsync.when(
                loading: () => const LinearProgressIndicator(
                  color: AppColors.navyPrimary,
                ),
                error: (e, _) => Text(
                  'Không tải được sổ địa chỉ: $e',
                  style: const TextStyle(fontSize: 12, color: AppColors.crimson),
                ),
                data: (List<SavedAddress> addrs) {
                  if (addrs.isEmpty) {
                    return _emptyBox(
                      'Người dùng chưa lưu địa chỉ nào trong Sổ địa chỉ.',
                    );
                  }
                  return Column(
                    children: [
                      for (final a in addrs) _AddressCard(address: a),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Lịch sử đơn hàng (${stats.orders.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              if (stats.orders.isEmpty)
                _emptyBox('Tài khoản này chưa phát sinh đơn hàng nào.')
              else
                for (final o in stats.orders.take(30))
                  _OrderHistoryCard(order: o),
              const SizedBox(height: 14),
              _AuditTraceCard(user: user, stats: stats, effTier: effTier),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyBox(String msg) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: adminCardDecoration(
        color: AppColors.surfaceLow,
        radius: 10,
        shadow: false,
      ),
      child: Text(
        msg,
        style: const TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
      ),
    );
  }
}

class _TierOverrideCard extends ConsumerStatefulWidget {
  const _TierOverrideCard({
    required this.user,
    required this.loyalty,
  });

  final UserProfile user;
  final CustomerLoyaltyProgress loyalty;

  @override
  ConsumerState<_TierOverrideCard> createState() => _TierOverrideCardState();
}

class _TierOverrideCardState extends ConsumerState<_TierOverrideCard> {
  final _reasonCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyTierOverride(String? val, String label) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final (adminUid, adminEmail) =
          await AdminRepository.readAdminActorFromRef(ref);
      final reasonText = _reasonCtrl.text.trim().isNotEmpty
          ? _reasonCtrl.text.trim()
          : 'Admin cập nhật hạng đặc cách trong Hồ sơ 360°';
      await ref.read(adminRepositoryProvider).updateUserTierOverride(
            targetUid: widget.user.uid,
            targetEmail: widget.user.email,
            tierOverride: val,
            newTierLabel: label,
            reason: reasonText,
            adminUid: adminUid,
            adminEmail: adminEmail,
          );
      if (mounted) {
        Navigator.of(context).pop();
        AppFeedback.showSnackBar(
          context,
          'Đã cập nhật hạng cho ${widget.user.email}: $label',
          backgroundColor: AppColors.emerald,
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Lỗi cập nhật hạng: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nextTier = widget.loyalty.nextSpendTier;
    final pct = (widget.loyalty.bracketProgress * 100).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: adminCardDecoration(
        color: AppColors.surfaceLow,
        radius: 12,
        shadow: false,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  nextTier != null
                      ? 'Tiến độ thăng hạng: ${widget.loyalty.currentTier.label} → ${nextTier.label}'
                      : 'Hạng thành viên: Đã đạt đỉnh VIP Kim Cương',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Text(
                '$pct%',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: widget.loyalty.currentTier.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: widget.loyalty.bracketProgress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceHighest,
              valueColor: AlwaysStoppedAnimation<Color>(
                nextTier?.color ?? AppColors.navyPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.loyalty.progressCalloutText,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '🎁 Quyền lợi đang hưởng: ${widget.loyalty.currentTier.benefitSummary}',
            style: const TextStyle(fontSize: 11.5, color: AppColors.outline),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _reasonCtrl,
            decoration: adminInputDecoration(
              label: 'Lý do ghi đè hạng (ghi Audit Log)',
              hint: 'VD: Khách hàng đối tác B2B chiến lược quý IV...',
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 9,
              ),
            ),
            style: const TextStyle(fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Ghi đè Hạng:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              for (final opt in <({String? val, String label})>[
                (val: null, label: 'Tự động theo chi tiêu'),
                (val: 'silver', label: '🥈 Hạng Bạc'),
                (val: 'gold', label: '👑 Hạng Vàng'),
                (val: 'vip', label: '💎 VIP Kim Cương'),
              ])
                ActionChip(
                  label: Text(
                    opt.label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: widget.user.tierOverride == opt.val
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: widget.user.tierOverride == opt.val
                          ? Colors.white
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                  backgroundColor: widget.user.tierOverride == opt.val
                      ? AppColors.navyPrimary
                      : Colors.white,
                  side: BorderSide(
                    color: widget.user.tierOverride == opt.val
                        ? AppColors.navyPrimary
                        : AppColors.line,
                  ),
                  onPressed: _saving
                      ? null
                      : () => _applyTierOverride(opt.val, opt.label),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuditTraceCard extends StatelessWidget {
  const _AuditTraceCard({
    required this.user,
    required this.stats,
    required this.effTier,
  });

  final UserProfile user;
  final AdminUserOrderStats stats;
  final CustomerTier effTier;

  @override
  Widget build(BuildContext context) {
    final latestOrder = stats.orders.isNotEmpty ? stats.orders.first : null;
    final items = <(IconData, Color, String, String)>[
      (
        Icons.verified_user_outlined,
        AppColors.navyPrimary,
        'Phân quyền & Trạng thái RBAC',
        '${user.isRootAdmin ? 'SUPER ADMIN (Gốc)' : user.role.name.toUpperCase()} • ${user.isActive ? 'Đang hoạt động' : 'Đang bị khóa'}',
      ),
      (
        Icons.workspace_premium_outlined,
        AppColors.flame,
        'Cơ chế tính hạng thành viên',
        user.tierOverride != null
            ? 'Đang ghi đè đặc cách: ${effTier.label} (Audit Logged)'
            : 'Tự động theo chi tiêu (${effTier.label})',
      ),
      if (latestOrder != null)
        (
          Icons.receipt_long_outlined,
          AppColors.emerald,
          'Giao dịch gần nhất: ${latestOrder.shortCode}',
          '${formatPrice(latestOrder.total)} • ${latestOrder.status.label}'
              '${latestOrder.createdAt != null ? ' • ${formatDateTime(latestOrder.createdAt!)}' : ''}',
        ),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: adminCardDecoration(
        color: AppColors.canvas,
        radius: 10,
        shadow: false,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history_edu_rounded,
                  size: 16, color: AppColors.navyPrimary),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Dấu vết định danh & kiểm toán (Audit Trace)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(items[i].$1, size: 15, color: items[i].$2),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].$3,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        items[i].$4,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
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

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address});

  final SavedAddress address;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: adminCardDecoration(
        color: AppColors.surfaceLow,
        radius: 10,
        shadow: false,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.place_outlined,
            size: 18,
            color: AppColors.navyPrimary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${address.receiverName} (${address.phone})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: address.isDefault
                            ? AppColors.emeraldBg
                            : AppColors.line,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        address.isDefault
                            ? '${address.label} (Mặc định)'
                            : address.label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: address.isDefault
                              ? AppColors.emerald
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  address.fullAddress,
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
    );
  }
}

class _OrderHistoryCard extends StatelessWidget {
  const _OrderHistoryCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final statusColor = order.status == OrderStatus.canceled
        ? AppColors.crimson
        : (order.status == OrderStatus.delivered ||
                order.status == OrderStatus.completed
            ? AppColors.emerald
            : AppColors.amberWarn);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: adminCardDecoration(radius: 10, shadow: false),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      order.shortCode,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyPrimary,
                        fontSize: 13.5,
                      ),
                    ),
                    if (order.createdAt != null)
                      Text(
                        formatDateTime(order.createdAt!),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.outline,
                        ),
                      ),
                    if (order.invoiceInfo?.required == true)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryFixed,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'VAT',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${order.firstItemName}${order.itemCount > 1 ? ' (+${order.itemCount - 1} món)' : ''} • ${order.paymentMethod.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatPrice(order.total),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: AppColors.flame,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${order.status.label} • ${order.paymentStatus.label}',
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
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

class _MiniKpi extends StatelessWidget {
  const _MiniKpi({
    required this.width,
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
    required this.bgColor,
  });

  final double width;
  final String label;
  final String value;
  final String sub;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurfaceVariant,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.outline),
          ),
        ],
      ),
    );
  }
}
