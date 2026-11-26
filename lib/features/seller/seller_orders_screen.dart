// lib/features/seller/seller_orders_screen.dart
// Màn hình Quản lý Đơn hàng cho Người bán: lọc thời gian/trạng thái, tìm kiếm, phân trang & thao tác đơn.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../catalog/catalog_providers.dart';
import '../orders/order_providers.dart';
import 'seller_providers.dart';
import 'widgets/seller_order_card.dart';
import 'widgets/seller_shared.dart';

class SellerOrdersScreen extends ConsumerStatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  ConsumerState<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends ConsumerState<SellerOrdersScreen> {
  final _currencyFmt = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
  final _searchCtrl = TextEditingController();

  SellerTimePreset _pendingPreset = SellerTimePreset.allTime;
  SellerTimePreset _appliedPreset = SellerTimePreset.allTime;
  DateTime? _pendingStart;
  DateTime? _pendingEnd;
  DateTime? _appliedStart;
  DateTime? _appliedEnd;
  OrderStatus? _pendingStatus;
  int _currentPage = 1;
  final Set<String> _autoCancelAttempted = <String>{};

  void _scheduleAutoCancelExpired(List<Order> orders) {
    final uid = ref.read(authStateProvider).value?.uid ?? '';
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

  static const int _pageSize = 20;
  static const _timePresets = [
    (preset: SellerTimePreset.allTime, label: 'Tất cả'),
    (preset: SellerTimePreset.today, label: 'Hôm nay'),
    (preset: SellerTimePreset.thisWeek, label: '7 ngày qua'),
    (preset: SellerTimePreset.last30Days, label: '30 ngày qua'),
  ];
  static const _statusChips = <OrderStatus?>[
    null,
    OrderStatus.pending,
    OrderStatus.confirmed,
    OrderStatus.packing,
    OrderStatus.shipped,
    OrderStatus.delivered,
    OrderStatus.canceled,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _pendingStatus = ref.read(sellerOrderFilterStatusProvider);
      final q = ref.read(sellerOrderSearchQueryProvider);
      if (q.isNotEmpty) _searchCtrl.text = q;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _selectTimePreset(SellerTimePreset preset) {
    final range = resolvePresetDateRange(preset);
    setState(() {
      _pendingPreset = preset;
      _pendingStart = range.start;
      _pendingEnd = range.end;
    });
  }

  Future<void> _pickCustomRange() async {
    final picked = await pickSellerDateRange(
      context,
      initialStart: _pendingStart,
      initialEnd: _pendingEnd,
      helpText: 'Chọn khoảng thời gian lọc đơn hàng',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pendingPreset = SellerTimePreset.custom;
      _pendingStart = picked.start;
      _pendingEnd = picked.end;
    });
  }

  void _applyFilters() {
    ref.read(sellerOrderFilterStatusProvider.notifier).set(_pendingStatus);
    ref.read(sellerOrderSearchQueryProvider.notifier).set(_searchCtrl.text.trim());
    setState(() {
      _appliedPreset = _pendingPreset;
      _appliedStart = _pendingStart;
      _appliedEnd = _pendingEnd;
      _currentPage = 1;
    });
  }

  void _resetFilters() {
    _searchCtrl.clear();
    ref.read(sellerOrderFilterStatusProvider.notifier).set(null);
    ref.read(sellerOrderSearchQueryProvider.notifier).set('');
    setState(() {
      _pendingPreset = SellerTimePreset.allTime;
      _appliedPreset = SellerTimePreset.allTime;
      _pendingStart = null;
      _pendingEnd = null;
      _appliedStart = null;
      _appliedEnd = null;
      _pendingStatus = null;
      _currentPage = 1;
    });
  }

  List<Order> _applyClientFilters(
    List<Order> orders,
    OrderStatus? status,
    String query,
  ) {
    return orders.where((o) {
      if (status != null && o.status != status) return false;
      if (_appliedStart != null && _appliedEnd != null) {
        final dt = o.createdAt;
        if (dt == null || dt.isBefore(_appliedStart!) || dt.isAfter(_appliedEnd!)) {
          return false;
        }
      }
      return matchesSellerQuery(query, [
        o.shortCode,
        o.id,
        o.shipping.receiverName,
        o.shipping.phone,
        o.firstItemName,
      ]);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);
    final appliedStatus = ref.watch(sellerOrderFilterStatusProvider);
    final appliedQuery = ref.watch(sellerOrderSearchQueryProvider);
    final products = ref.watch(allCatalogProductsProvider).value ?? [];
    final productImages = {
      for (final p in products)
        p.id: p.imageData ?? (p.images.isNotEmpty ? p.images.first : null),
    };
    final db = ref.watch(firestoreProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ordersAsync.when(
        loading: () => const AppLoadingState(message: 'Đang tải danh sách đơn hàng...'),
        error: (err, _) => AppErrorState(message: 'Lỗi tải đơn hàng: $err'),
        data: (orders) {
          _scheduleAutoCancelExpired(orders);
          final customerTiers = <String, CustomerTier>{};
          final ordersByUser = <String, List<Order>>{};
          for (final o in orders) {
            ordersByUser.putIfAbsent(o.userId, () => []).add(o);
          }
          ordersByUser.forEach((uid, list) {
            customerTiers[uid] = CustomerLoyaltyProgress.fromOrders(list).currentTier;
          });

          final statusCounts = <OrderStatus, int>{};
          for (final o in orders) {
            statusCounts[o.status] = (statusCounts[o.status] ?? 0) + 1;
          }

          final filtered = _applyClientFilters(orders, appliedStatus, appliedQuery);
          final slice =
              AppPaginationBar.slice(filtered, page: _currentPage, pageSize: _pageSize);
          final hasFilters = appliedQuery.isNotEmpty ||
              appliedStatus != null ||
              _appliedPreset != SellerTimePreset.allTime;

          return LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 760;
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16 : 28,
                  vertical: isMobile ? 16 : 24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(filtered.length, orders.length, isMobile),
                        const SizedBox(height: 20),
                        _buildStatsRow(orders, isMobile),
                        const SizedBox(height: 18),
                        _buildFilterCard(orders, statusCounts, isMobile),
                        const SizedBox(height: 18),
                        if (slice.items.isEmpty)
                          AppEmptyState(
                            icon: Icons.inbox_rounded,
                            title: 'Không tìm thấy đơn hàng nào',
                            subtitle: hasFilters
                                ? 'Không có đơn hàng nào khớp với bộ lọc hiện tại.'
                                : 'Chưa có đơn hàng nào từ khách hàng.',
                            action: hasFilters
                                ? OutlinedButton.icon(
                                    onPressed: _resetFilters,
                                    icon: const Icon(Icons.refresh_rounded, size: 17),
                                    label: const Text('Đặt lại bộ lọc'),
                                  )
                                : null,
                          )
                        else ...[
                          for (final order in slice.items) ...[
                            SellerOrderCard(
                              order: order,
                              currencyFormat: _currencyFmt,
                              db: db,
                              productImages: productImages,
                              customerTier: customerTiers[order.userId],
                            ),
                            const SizedBox(height: 14),
                          ],
                          AppPaginationBar(
                            currentPage: slice.currentPage,
                            totalPages: slice.totalPages,
                            totalItems: filtered.length,
                            startIndex: slice.startIndex,
                            endIndex: slice.endIndex,
                            itemLabel: 'đơn hàng',
                            onPageChanged: (p) => setState(() => _currentPage = p),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeader(int showing, int total, bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'KÊNH NGƯỜI BÁN  ›  ĐƠN HÀNG & XỬ LÝ',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyPrimary,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Quản lý Đơn hàng',
                style: TextStyle(
                  fontSize: isMobile ? 21 : 25,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Duyệt đơn, trừ tồn kho tự động, xác nhận thanh toán và theo dõi vận chuyển.',
                style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
          SellerStatusPill(
            label: 'Hiển thị $showing / $total đơn',
            bgColor: AppColors.surfaceLow,
            fgColor: AppColors.navyPrimary,
            borderColor: AppColors.line,
            borderRadius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            fontSize: 12.5,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(List<Order> orders, bool isMobile) {
    final cards = [
      (
        label: 'Chờ duyệt',
        count: orders.where((o) => o.status == OrderStatus.pending).length,
        icon: Icons.hourglass_top_rounded,
        bg: AppColors.flameSoft,
        fg: AppColors.flame,
      ),
      (
        label: 'Đã duyệt',
        count: orders.where((o) => o.status == OrderStatus.confirmed).length,
        icon: Icons.check_circle_outline_rounded,
        bg: AppColors.surfaceLow,
        fg: AppColors.navyPrimary,
      ),
      (
        label: 'Đang giao',
        count: orders
            .where((o) =>
                o.status == OrderStatus.packing || o.status == OrderStatus.shipped)
            .length,
        icon: Icons.local_shipping_outlined,
        bg: AppColors.surfaceContainer,
        fg: AppColors.tertiary,
      ),
      (
        label: 'Thành công',
        count: orders
            .where((o) =>
                o.status == OrderStatus.delivered ||
                o.status == OrderStatus.completed)
            .length,
        icon: Icons.verified_rounded,
        bg: AppColors.emeraldBg,
        fg: AppColors.emerald,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = isMobile ? 2 : 4;
        const spacing = 12.0;
        final cardWidth =
            ((constraints.maxWidth - spacing * (cols - 1)) / cols)
                .floorToDouble();
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final c in cards)
              SizedBox(
                width: cardWidth,
                child: AppMetricCard(
                  title: c.label,
                  value: '${c.count}',
                  icon: c.icon,
                  color: c.fg,
                  iconBgColor: c.bg,
                  valueColor: AppColors.onSurface,
                  valueFirst: true,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFilterCard(
    List<Order> orders,
    Map<OrderStatus, int> counts,
    bool isMobile,
  ) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SellerTimePresetRow(
            presets: _timePresets,
            selectedPreset: _pendingPreset,
            startDate: _pendingStart,
            endDate: _pendingEnd,
            onSelectPreset: _selectTimePreset,
            onPickCustomRange: _pickCustomRange,
          ),
          const Divider(height: 22, color: AppColors.line),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final status in _statusChips)
                _buildStatusChip(
                  status: status,
                  count: status == null ? orders.length : (counts[status] ?? 0),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SellerSearchFilterRow(
            controller: _searchCtrl,
            hintText: 'Tìm theo mã đơn hàng, tên khách hàng hoặc số điện thoại...',
            isMobile: isMobile,
            onApply: _applyFilters,
            onReset: _resetFilters,
            onChanged: () => setState(() {}),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip({required OrderStatus? status, required int count}) {
    final isSelected = _pendingStatus == status;
    final label = status == null
        ? 'Tất cả'
        : (status == OrderStatus.packing ? 'Đang đóng gói' : status.label);
    final dotColor = status != null ? sellerOrderStatusColor(status) : null;

    return InkWell(
      onTap: () => setState(() => _pendingStatus = status),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.navyPrimary : AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected ? AppColors.navyPrimary : AppColors.line,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              '$label ($count)',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
