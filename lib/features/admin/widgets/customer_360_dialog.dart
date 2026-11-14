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
    final nextTier = loyalty.nextSpendTier;
    final pct = (loyalty.bracketProgress * 100).round();
    final initial = user.displayName.isNotEmpty
        ? user.displayName[0].toUpperCase()
        : (user.email.isNotEmpty ? user.email[0].toUpperCase() : 'U');

    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 640;
    final availW = (screenSize.width - (isMobile ? 24.0 : 80.0) - 48.0)
        .clamp(200.0, 720.0);
    final kpiItemW = availW > 540
        ? (availW - 31) / 4
        : (availW - 11) / 2;

    return AlertDialog(
      insetPadding: adminDialogInsetPadding(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: isMobile
          ? const EdgeInsets.fromLTRB(16, 14, 10, 10)
          : const EdgeInsets.fromLTRB(22, 18, 16, 12),
      title: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: effTier.bgColor,
            child: Text(
              initial,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: effTier.color,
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
                      ),
                    ),
                    adminPillBadge(
                      effTier.label,
                      fg: effTier.color,
                      bg: effTier.bgColor,
                      borderColor: Colors.transparent,
                      radius: 12,
                    ),
                    if (highCancelRisk)
                      adminPillBadge(
                        '⚠ Tỉ lệ huỷ cao',
                        fg: AppColors.err,
                        bg: AppColors.errLight,
                        borderColor: Colors.transparent,
                        fontSize: 11,
                        radius: 12,
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${user.email}${user.phone.isNotEmpty ? ' • ${user.phone}' : ''} • UID: ${user.uid}',
                  style: const TextStyle(fontSize: 12, color: AppColors.ink3),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: adminDialogBody(
        maxWidth: availW,
        maxHeight: screenSize.height * 0.72,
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
                      'TỔNG ĐƠN HÀNG',
                      '${stats.totalOrders} đơn',
                      '${stats.completedOrders} xong • ${stats.canceledOrders} huỷ',
                      const Color(0xFF2563EB),
                    ),
                    (
                      'CHI TIÊU HỢP LỆ',
                      formatPrice(stats.validSpent),
                      '${stats.vatOrdersCount} đơn yêu cầu VAT',
                      const Color(0xFF10B981),
                    ),
                    (
                      'HOÀN THÀNH / HUỶ',
                      '${stats.completionRate.toStringAsFixed(0)}%',
                      'Huỷ: ${stats.cancelRate.toStringAsFixed(0)}%',
                      highCancelRisk
                          ? AppColors.err
                          : const Color(0xFF8B5CF6),
                    ),
                    (
                      'TRUNG BÌNH / ĐƠN',
                      formatPrice(stats.averageOrderValue),
                      'Giá trị đơn hợp lệ',
                      const Color(0xFFD97706),
                    ),
                  ])
                    _MiniKpi(
                      width: kpiItemW,
                      label: kpi.$1,
                      value: kpi.$2,
                      sub: kpi.$3,
                      color: kpi.$4,
                    ),
                ],
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: adminCardDecoration(
                color: const Color(0xFFF8FAFC),
                radius: 12,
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
                              ? 'Tiến độ thăng hạng: ${loyalty.currentTier.label} → ${nextTier.label}'
                              : 'Hạng thành viên: Đã đạt đỉnh VIP Kim Cương',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink1,
                          ),
                        ),
                      ),
                      Text(
                        '$pct%',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: loyalty.currentTier.color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: loyalty.bracketProgress,
                      minHeight: 8,
                      backgroundColor: AppColors.line,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        nextTier?.color ?? loyalty.currentTier.color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    loyalty.progressCalloutText,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '🎁 Quyền lợi đang hưởng: ${loyalty.currentTier.benefitSummary}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.ink3),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Đặc cách Hạng:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink2,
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
                              fontWeight: user.tierOverride == opt.val
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: user.tierOverride == opt.val
                                  ? Colors.white
                                  : AppColors.ink2,
                            ),
                          ),
                          backgroundColor: user.tierOverride == opt.val
                              ? AppColors.brand600
                              : Colors.white,
                          side: BorderSide(
                            color: user.tierOverride == opt.val
                                ? AppColors.brand600
                                : AppColors.line2,
                          ),
                          onPressed: () async {
                            final (adminUid, adminEmail) =
                                await AdminRepository.readAdminActorFromRef(ref);
                            await ref
                                .read(adminRepositoryProvider)
                                .updateUserTierOverride(
                                  targetUid: user.uid,
                                  targetEmail: user.email,
                                  tierOverride: opt.val,
                                  newTierLabel: opt.label,
                                  reason:
                                      'Admin cập nhật hạng đặc cách trong Hồ sơ 360°',
                                  adminUid: adminUid,
                                  adminEmail: adminEmail,
                                );
                            if (context.mounted) {
                              Navigator.of(context).pop();
                              AppFeedback.showSnackBar(
                                context,
                                'Đã cập nhật hạng cho ${user.email}: ${opt.label}',
                                backgroundColor: AppColors.ok,
                              );
                            }
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Sổ địa chỉ nhận hàng đã lưu',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            const SizedBox(height: 8),
            addressesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text(
                'Không tải được sổ địa chỉ: $e',
                style: const TextStyle(fontSize: 12, color: Colors.red),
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
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            const SizedBox(height: 8),
            if (stats.orders.isEmpty)
              _emptyBox('Tài khoản này chưa phát sinh đơn hàng nào.')
            else
              for (final o in stats.orders.take(30)) _OrderHistoryCard(order: o),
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
        color: const Color(0xFFF8FAFC),
        radius: 8,
      ),
      child: Text(
        msg,
        style: const TextStyle(fontSize: 12.5, color: AppColors.ink3),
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
        color: const Color(0xFFF8FAFC),
        radius: 8,
      ),
      child: Row(
        children: [
          const Icon(Icons.place_outlined, size: 18, color: AppColors.brand600),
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
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: address.isDefault
                            ? AppColors.okLight
                            : AppColors.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        address.isDefault
                            ? '${address.label} (Mặc định)'
                            : address.label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: address.isDefault
                              ? AppColors.okDark
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  address.fullAddress,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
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
        ? AppColors.err
        : (order.status == OrderStatus.delivered ||
                order.status == OrderStatus.completed
            ? AppColors.okDark
            : const Color(0xFFD97706));

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: adminCardDecoration(radius: 8),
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
                        color: AppColors.brand600,
                        fontSize: 13.5,
                      ),
                    ),
                    if (order.createdAt != null)
                      Text(
                        formatDateTime(order.createdAt!),
                        style: const TextStyle(fontSize: 12, color: AppColors.ink3),
                      ),
                    if (order.invoiceInfo?.required == true)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppColors.brand50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'VAT',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brand600,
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
                  style: const TextStyle(fontSize: 12.5, color: AppColors.ink2),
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
                    color: AppColors.ink1,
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
  });

  final double width;
  final String label;
  final String value;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.ink3,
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
            style: const TextStyle(fontSize: 11, color: AppColors.ink3),
          ),
        ],
      ),
    );
  }
}
