// lib/core/customer_tier.dart
// Hệ thống Hạng thành viên (Loyalty Tier) và tính toán tiến độ thăng hạng
// dùng chung cho trang Tài khoản Khách hàng (/account), Giỏ hàng (/cart),
// Thanh toán (/checkout), Quản lý Đơn hàng Seller (/seller/orders) và
// Quản trị Người dùng (/admin/users).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/catalog/catalog_providers.dart';
import '../features/orders/order_providers.dart';
import '../models/order.dart';
import 'firebase_providers.dart';
import 'format.dart';

enum CustomerTier {
  newbie(
    label: 'Khách mới',
    badgeIcon: Icons.person_outline,
    minSpent: 0,
    discountPercent: 0,
    maxDiscountAmount: 0,
    freeShipThreshold: 5000000,
    color: Color(0xFF64748B),
    bgColor: Color(0xFFF8FAFC),
    borderColor: Color(0xFFE2E8F0),
    gradientColors: [Color(0xFF475569), Color(0xFF64748B)],
    benefitSummary: 'Miễn phí giao hàng cho đơn từ 5.000.000₫',
  ),
  member(
    label: 'Thành viên',
    badgeIcon: Icons.verified_user_outlined,
    minSpent: 0,
    discountPercent: 0.5,
    maxDiscountAmount: 50000,
    freeShipThreshold: 3000000,
    color: Color(0xFF0369A1),
    bgColor: Color(0xFFE0F2FE),
    borderColor: Color(0xFFBAE6FD),
    gradientColors: [Color(0xFF0284C7), Color(0xFF38BDF8)],
    benefitSummary:
        'Giảm thêm 0.5% (tối đa 50.000₫) • Miễn phí ship đơn từ 3.000.000₫',
  ),
  silver(
    label: 'Hạng Bạc',
    badgeIcon: Icons.workspace_premium_outlined,
    minSpent: 5000000,
    discountPercent: 1.0,
    maxDiscountAmount: 150000,
    freeShipThreshold: 2000000,
    color: Color(0xFF334155),
    bgColor: Color(0xFFF1F5F9),
    borderColor: Color(0xFFCBD5E1),
    gradientColors: [Color(0xFF334155), Color(0xFF64748B)],
    benefitSummary:
        'Giảm thêm 1% (tối đa 150.000₫) • Miễn phí ship đơn từ 2.000.000₫',
  ),
  gold(
    label: 'Hạng Vàng',
    badgeIcon: Icons.military_tech_rounded,
    minSpent: 20000000,
    discountPercent: 2.0,
    maxDiscountAmount: 400000,
    freeShipThreshold: 0,
    color: Color(0xFFB45309),
    bgColor: Color(0xFFFEF3C7),
    borderColor: Color(0xFFFDE68A),
    gradientColors: [Color(0xFFB45309), Color(0xFFF59E0B)],
    benefitSummary:
        'Giảm thêm 2% (tối đa 400.000₫) • Miễn phí giao hàng mọi đơn',
  ),
  vip(
    label: 'VIP Kim Cương',
    badgeIcon: Icons.diamond_outlined,
    minSpent: 50000000,
    discountPercent: 3.0,
    maxDiscountAmount: 1000000,
    freeShipThreshold: 0,
    color: Color(0xFF7C3AED),
    bgColor: Color(0xFFF3E8FF),
    borderColor: Color(0xFFDDD6FE),
    gradientColors: [Color(0xFF6D28D9), Color(0xFF9333EA)],
    benefitSummary:
        'Giảm thêm 3% (tối đa 1.000.000₫) • Miễn phí ship mọi đơn & Ưu tiên xử lý',
  );

  const CustomerTier({
    required this.label,
    required this.badgeIcon,
    required this.minSpent,
    required this.discountPercent,
    required this.maxDiscountAmount,
    required this.freeShipThreshold,
    required this.color,
    required this.bgColor,
    required this.borderColor,
    required this.gradientColors,
    required this.benefitSummary,
  });

  final String label;
  final IconData badgeIcon;
  final num minSpent;
  final double discountPercent;
  final num maxDiscountAmount;
  final num freeShipThreshold;
  final Color color;
  final Color bgColor;
  final Color borderColor;
  final List<Color> gradientColors;
  final String benefitSummary;

  /// Tính số tiền giảm giá theo hạng thành viên dựa trên tạm tính đơn hàng.
  num calculateTierDiscount(num subtotal) {
    if (subtotal <= 0 || discountPercent <= 0) return 0;
    final raw = (subtotal * (discountPercent / 100)).round();
    return raw > maxDiscountAmount ? maxDiscountAmount : raw;
  }

  /// Kiểm tra đơn hàng có đủ điều kiện miễn phí vận chuyển theo hạng hay không.
  bool isFreeShipping(num subtotal) {
    if (subtotal <= 0) return false;
    return subtotal >= freeShipThreshold;
  }

  /// Chuỗi phần trăm hiển thị đẹp (VD: '0.5%', '1%', '2%', '3%').
  String get formattedDiscountPercent {
    return discountPercent == discountPercent.roundToDouble()
        ? '${discountPercent.toInt()}%'
        : '$discountPercent%';
  }

  static CustomerTier? fromOverrideName(String? raw) {
    if (raw == null || raw.trim().isEmpty || raw == 'auto') return null;
    for (final t in CustomerTier.values) {
      if (t.name == raw.trim()) return t;
    }
    return null;
  }

  static CustomerTier fromStats({
    required num validSpent,
    required int totalOrders,
    String? tierOverride,
  }) {
    final override = fromOverrideName(tierOverride);
    if (override != null) return override;
    if (validSpent >= 50000000) return CustomerTier.vip;
    if (validSpent >= 20000000) return CustomerTier.gold;
    if (validSpent >= 5000000) return CustomerTier.silver;
    if (totalOrders > 0) return CustomerTier.member;
    return CustomerTier.newbie;
  }
}

/// Thông tin chi tiết tiến độ thăng hạng của khách hàng.
class CustomerLoyaltyProgress {
  const CustomerLoyaltyProgress({
    required this.currentTier,
    required this.validSpent,
    required this.totalOrders,
    required this.validOrders,
    required this.completedOrders,
    required this.canceledOrders,
    this.isOverridden = false,
  });

  factory CustomerLoyaltyProgress.fromOrders(
    List<Order> orders, {
    String? tierOverride,
  }) {
    num validSpent = 0;
    int validOrders = 0;
    int completedOrders = 0;
    int canceledOrders = 0;

    for (final o in orders) {
      if (o.status == OrderStatus.canceled) {
        canceledOrders++;
      } else {
        if (o.status == OrderStatus.completed ||
            o.status == OrderStatus.delivered) {
          completedOrders++;
        }
        if (o.paymentStatus != PaymentStatus.refunded) {
          validSpent += o.total;
          validOrders++;
        }
      }
    }

    final override = CustomerTier.fromOverrideName(tierOverride);
    final naturalTier = CustomerTier.fromStats(
      validSpent: validSpent,
      totalOrders: orders.length,
    );

    return CustomerLoyaltyProgress(
      currentTier: override ?? naturalTier,
      validSpent: validSpent,
      totalOrders: orders.length,
      validOrders: validOrders,
      completedOrders: completedOrders,
      canceledOrders: canceledOrders,
      isOverridden: override != null,
    );
  }

  final CustomerTier currentTier;
  final num validSpent;
  final int totalOrders;
  final int validOrders;
  final int completedOrders;
  final int canceledOrders;
  final bool isOverridden;

  /// Hạng tiếp theo theo mốc chi tiêu (Bạc 5tr -> Vàng 20tr -> VIP Kim Cương 50tr).
  CustomerTier? get nextSpendTier {
    if ( currentTier == CustomerTier.vip || validSpent >= 50000000) {
      return null;
    }
    if (currentTier == CustomerTier.gold || validSpent >= 20000000) {
      return CustomerTier.vip;
    }
    if (currentTier == CustomerTier.silver || validSpent >= 5000000) {
      return CustomerTier.gold;
    }
    return CustomerTier.silver;
  }

  /// Mốc chi tiêu bắt đầu của chặng hiện tại.
  num get currentBracketFloor {
    if (validSpent >= 50000000) return 50000000;
    if (validSpent >= 20000000) return 20000000;
    if (validSpent >= 5000000) return 5000000;
    return 0;
  }

  /// Mốc chi tiêu cần đạt cho hạng tiếp theo.
  num get nextBracketCeiling {
    final next = nextSpendTier;
    return next?.minSpent ?? 50000000;
  }

  /// Số tiền còn thiếu để lên hạng tiếp theo (0 nếu đã đạt VIP Kim Cương).
  num get remainingToNextTier {
    final next = nextSpendTier;
    if (next == null) return 0;
    final diff = next.minSpent - validSpent;
    return diff > 0 ? diff : 0;
  }

  /// Tỷ lệ hoàn thành trong chặng hiện tại (0.0 -> 1.0) để vẽ thanh tiến độ.
  double get bracketProgress {
    final next = nextSpendTier;
    if (next == null) return 1.0;
    final floor = currentBracketFloor;
    final ceiling = next.minSpent;
    if (ceiling <= floor) return 1.0;
    final ratio = (validSpent - floor) / (ceiling - floor);
    return ratio.clamp(0.0, 1.0).toDouble();
  }

  /// Tỷ lệ hoàn thành trên tổng lộ trình 50.000.000₫ (0.0 -> 1.0).
  double get overallVipProgress {
    return (validSpent / 50000000).clamp(0.0, 1.0).toDouble();
  }

  /// Câu mô tả ngắn gọn còn thiếu bao nhiêu để lên hạng tiếp theo.
  String get progressCalloutText {
    final next = nextSpendTier;
    if (next == null) {
      return 'Chúc mừng! Bạn đã đạt hạng cao nhất VIP Kim Cương với toàn bộ đặc quyền ưu đãi.';
    }
    return 'Còn thiếu ${formatPrice(remainingToNextTier)} nữa để thăng hạng ${next.label} (mốc ${formatPrice(next.minSpent)})';
  }
}

/// Provider tính tiến độ & hạng thành viên hiện tại của người dùng đang đăng nhập.
final currentCustomerLoyaltyProvider = Provider<CustomerLoyaltyProgress>((ref) {
  final user = ref.watch(authStateProvider).value;
  final uid = user?.uid ?? '';
  final profile =
      uid.isNotEmpty ? ref.watch(userProfileProvider(uid)).value : null;
  final orders = ref.watch(myOrdersProvider).value ?? const <Order>[];

  return CustomerLoyaltyProgress.fromOrders(
    orders,
    tierOverride: profile?.tierOverride,
  );
});
