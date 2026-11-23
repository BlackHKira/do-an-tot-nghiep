// lib/features/orders/orders_screen.dart
// Màn hình Danh sách Đơn hàng của tôi (Stitch Screen 11 UC-14) —
// White AppBar, Search + 6 pill status tabs, Order cards kèm 5-step Horizontal Fulfillment Stepper
// & WebFooter.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../catalog/catalog_providers.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'order_detail_screen.dart';
import 'order_providers.dart';

const _kOrderTabs = <(String, Set<OrderStatus>?)>[
  ('Tất cả', null),
  ('Chờ xác nhận', {OrderStatus.pending}),
  ('Đang chuẩn bị', {OrderStatus.confirmed, OrderStatus.packing}),
  ('Đang giao', {OrderStatus.shipped}),
  ('Đã giao', {OrderStatus.delivered, OrderStatus.completed}),
  ('Đã huỷ', {OrderStatus.canceled}),
];

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  int _selectedTabIndex = 0;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  final Set<String> _autoCancelAttempted = <String>{};

  void _scheduleAutoCancelExpired(List<Order> orders, String uid) {
    if (uid.isEmpty) return;
    final expired = orders
        .where((o) => o.isVietQrExpired() && _autoCancelAttempted.add(o.id))
        .toList();
    if (expired.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref
          .read(orderRepositoryProvider)
          .autoCancelExpiredVietQrOrders(expired, actorUid: uid);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Order> _filterOrders(List<Order> orders, int tabIndex) {
    final allowed = _kOrderTabs[tabIndex].$2;
    final byTab = allowed == null
        ? orders
        : orders.where((o) => allowed.contains(o.status)).toList();

    final q = normalizeSearch(_searchQuery);
    if (q.isEmpty) return byTab;

    return byTab.where((o) {
      final code = normalizeSearch(o.shortCode);
      final id = normalizeSearch(o.id);
      final item = normalizeSearch(o.firstItemName);
      final receiver = normalizeSearch(o.shipping.receiverName);
      return code.contains(q) ||
          id.contains(q) ||
          item.contains(q) ||
          receiver.contains(q);
    }).toList();
  }

  int _countForTab(List<Order> allOrders, int tabIndex) {
    final allowed = _kOrderTabs[tabIndex].$2;
    if (allowed == null) return allOrders.length;
    return allOrders.where((o) => allowed.contains(o.status)).length;
  }

  @override
  Widget build(BuildContext context) {
    final myOrdersAsync = ref.watch(myOrdersProvider);
    final user = ref.watch(authStateProvider).value;
    final uid = user?.uid ?? '';
    final profile =
        uid.isNotEmpty ? ref.watch(userProfileProvider(uid)).value : null;
    final loyalty = ref.watch(currentCustomerLoyaltyProvider);

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 900;
    final isMobile = screenWidth < 600;

    final displayName = (profile?.displayName.isNotEmpty ?? false)
        ? profile!.displayName
        : (user?.email?.split('@').first ?? 'Khách hàng');

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Đơn hàng của tôi',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.onSurface,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.line),
        ),
      ),
      body: myOrdersAsync.when(
        loading: () => const AppLoadingState(),
        error: (e, _) => AppErrorState(message: 'Lỗi tải danh sách đơn hàng: $e'),
        data: (allOrders) {
          _scheduleAutoCancelExpired(allOrders, uid);
          final filtered = _filterOrders(allOrders, _selectedTabIndex);

          return ListView(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isMobile ? 12 : 20,
                      isMobile ? 14 : 24,
                      isMobile ? 12 : 20,
                      32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeaderBanner(
                          context,
                          displayName: displayName,
                          tier: loyalty.currentTier,
                          isWide: isWide,
                          isMobile: isMobile,
                        ),
                        SizedBox(height: isMobile ? 14 : 20),
                        _buildSearchAndStatusPills(allOrders),
                        SizedBox(height: isMobile ? 14 : 20),
                        if (filtered.isEmpty)
                          CustomerCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 40,
                            ),
                            radius: 16,
                            child: AppEmptyState(
                              icon: Icons.receipt_long_outlined,
                              title: _searchQuery.isNotEmpty
                                  ? 'Không tìm thấy đơn hàng khớp từ khoá'
                                  : (_selectedTabIndex == 0
                                      ? 'Bạn chưa có đơn hàng nào'
                                      : 'Không có đơn hàng nào trong mục này'),
                              subtitle:
                                  'Hãy dạo một vòng cửa hàng và chọn những món đồ điện tử ưng ý nhé!',
                              action: ElevatedButton(
                                onPressed: () => context.go('/'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.navyPrimary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text('Khám phá sản phẩm ngay'),
                              ),
                            ),
                          )
                        else
                          Column(
                            children: [
                              for (final order in filtered)
                                _OrderCard(order: order, isMobile: isMobile),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const WebFooter(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeaderBanner(
    BuildContext context, {
    required String displayName,
    required CustomerTier tier,
    required bool isWide,
    required bool isMobile,
  }) {
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const CustomerBadge(
              label: 'ĐƠN HÀNG & HẬU MÃI',
              bgColor: AppColors.navyPrimary,
              fgColor: Colors.white,
              fontSize: 10.5,
              radius: 6,
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            ),
            const Text(
              '• Đồng bộ tức thì với hệ thống DHHShop',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Theo Dõi & Quản Lý Đơn Hàng',
          style: TextStyle(
            fontSize: isMobile ? 20 : 26,
            fontWeight: FontWeight.w800,
            color: AppColors.onSurface,
            letterSpacing: -0.4,
          ),
        ),
      ],
    );

    final loyaltyCard = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceHigh),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primaryFixed),
            ),
            child: Icon(tier.badgeIcon, size: 19, color: AppColors.navyPrimary),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    CustomerBadge(
                      label: tier.label,
                      bgColor: AppColors.navyPrimary,
                      fgColor: Colors.white,
                      fontSize: 10,
                      radius: 6,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  tier.benefitSummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
    );

    if (!isWide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          left,
          const SizedBox(height: 12),
          loyaltyCard,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: left),
        const SizedBox(width: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: loyaltyCard,
        ),
      ],
    );
  }

  Widget _buildSearchAndStatusPills(List<Order> allOrders) {
    return CustomerCard(
      padding: const EdgeInsets.all(16),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText:
                  'Tìm theo mã đơn (#DHH...), tên sản phẩm hoặc người nhận...',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AppColors.outline,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.outline,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
              filled: true,
              fillColor: AppColors.surfaceLow,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.surfaceHigh),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.surfaceHigh),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _kOrderTabs.length; i++)
                _StatusPillTab(
                  label: _kOrderTabs[i].$1,
                  count: _countForTab(allOrders, i),
                  selected: _selectedTabIndex == i,
                  isProcessingHighlight: i == 1 || i == 2,
                  onTap: () => setState(() => _selectedTabIndex = i),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPillTab extends StatelessWidget {
  const _StatusPillTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.isProcessingHighlight,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final bool isProcessingHighlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeBg =
        isProcessingHighlight ? AppColors.flameBright : AppColors.navyPrimary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? activeBg : AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? activeBg : AppColors.surfaceHigh,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected && isProcessingHighlight) ...[
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? Colors.white : AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.22)
                    : Colors.white,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? Colors.white
                      : (isProcessingHighlight && count > 0
                          ? AppColors.flame
                          : AppColors.navyPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.isMobile});

  final Order order;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final isPaid = order.paymentStatus == PaymentStatus.paid;
    final isRefunded = order.paymentStatus == PaymentStatus.refunded;
    final (Color payBadgeBg, Color payBadgeFg) = isRefunded
        ? (AppColors.infoLight, AppColors.infoDark)
        : order.needsRefund
            ? (AppColors.amberBg, AppColors.amberWarn)
            : order.isCanceledUnpaid
                ? (AppColors.surfaceLow, AppColors.onSurfaceVariant)
                : isPaid
                    ? (AppColors.emeraldBg, AppColors.emerald)
                    : (AppColors.flameSoft, AppColors.flame);

    return CustomerCard(
      margin: const EdgeInsets.only(bottom: 18),
      padding: EdgeInsets.zero,
      radius: 16,
      child: InkWell(
        onTap: () => context.push('/order/${order.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header strip
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 14 : 18,
                vertical: 12,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_shipping_outlined,
                            size: 18,
                            color: AppColors.navyPrimary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Đơn Hàng #${order.shortCode}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      StitchOrderStatusBadge(status: order.status),
                      if (order.createdAt != null)
                        Text(
                          'Đặt lúc: ${formatDateTime(order.createdAt!)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  CustomerBadge(
                    label: order.paymentMethod == PaymentMethod.bankTransfer
                        ? 'VietQR (Napas 24/7)'
                        : 'Thanh toán COD',
                    icon: order.paymentMethod == PaymentMethod.bankTransfer
                        ? Icons.qr_code_2_rounded
                        : Icons.payments_outlined,
                    bgColor: Colors.white,
                    borderColor: AppColors.line,
                    fgColor: AppColors.navyPrimary,
                    fontSize: 11.5,
                    radius: 8,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.all(isMobile ? 14 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (order.status != OrderStatus.canceled) ...[
                    OrderFulfillmentStepper(
                      status: order.status,
                      createdAt: order.createdAt,
                      compact: true,
                    ),
                    const SizedBox(height: 16),
                  ] else if (order.cancelReason != null &&
                      order.cancelReason!.isNotEmpty) ...[
                    CustomerBanner(
                      bgColor: AppColors.crimsonBg,
                      borderColor: const Color(0xFFFCA5A5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      icon: Icons.cancel_outlined,
                      iconColor: AppColors.crimson,
                      child: Text(
                        'Lý do huỷ: ${order.cancelReason}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.onCrimsonBg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Product snapshot row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.surfaceHigh),
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.firstItemName.isNotEmpty
                                  ? order.firstItemName
                                  : 'Đơn hàng đồ điện tử',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  order.itemCount > 1
                                      ? 'Tổng cộng ${order.itemCount} sản phẩm'
                                      : '1 sản phẩm',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                CustomerBadge(
                                  label: order.displayPaymentStatusLabel,
                                  bgColor: payBadgeBg,
                                  fgColor: payBadgeFg,
                                  fontSize: 10.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  // Bottom total & action buttons
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Tổng thanh toán: ',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            formatPrice(order.total),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppColors.flame,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (order.awaitingTransfer) ...[
                            OutlinedButton.icon(
                              onPressed: () =>
                                  context.push('/qr?orderId=${order.id}'),
                              icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                              label: const Text('Mã QR'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.flame,
                                side: const BorderSide(color: AppColors.flame),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          ElevatedButton(
                            onPressed: () => context.push('/order/${order.id}'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.navyPrimary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Xem chi tiết',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
