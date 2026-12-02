part of 'admin_dashboard_screen.dart';

extension _AdminDashboardScreenCharts on _AdminDashboardScreenState {
  Widget _buildFulfillmentFlowCard(List<Order> orders) {
    final counts = <OrderStatus, int>{for (final s in OrderStatus.values) s: 0};
    for (final o in orders) {
      counts[o.status] = (counts[o.status] ?? 0) + 1;
    }

    final pendingCount = counts[OrderStatus.pending] ?? 0;
    final confirmedCount = counts[OrderStatus.confirmed] ?? 0;
    final packingCount = counts[OrderStatus.packing] ?? 0;
    final shippedCount = counts[OrderStatus.shipped] ?? 0;
    final deliveredCount = counts[OrderStatus.delivered] ?? 0;
    final completedCount = counts[OrderStatus.completed] ?? 0;
    final canceledCount = counts[OrderStatus.canceled] ?? 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _stitchCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quy Trình Xử Lý Đơn Hàng',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Trạng thái luân chuyển thời gian thực theo 5 chặng',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.flameSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Fulfillment Flow',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.flame,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _FulfillmentStageTile(
            stepNumber: '1',
            title: 'Đơn Mới Tạo (Pending)',
            subtitle: 'Cần duyệt đối soát thanh toán & trừ kho',
            count: pendingCount,
            badgeColor:
                pendingCount > 0 ? AppColors.crimson : AppColors.onSurface,
            highlightStep: true,
            onTap: () => _navigateOrdersWithFilter(OrderStatus.pending),
          ),
          const SizedBox(height: 10),
          _FulfillmentStageTile(
            stepNumber: '2',
            title: 'Đã Xác Nhận & Đóng Gói',
            subtitle:
                'Đã duyệt ($confirmedCount) · Đang đóng gói ($packingCount)',
            count: confirmedCount + packingCount,
            badgeColor: AppColors.navyPrimary,
            onTap: () => _navigateOrdersWithFilter(OrderStatus.packing),
          ),
          const SizedBox(height: 10),
          _FulfillmentStageTile(
            stepNumber: '3',
            title: 'Đang Giao Bưu Tá (Shipped)',
            subtitle: 'Đơn vị vận chuyển đang giao tới khách',
            count: shippedCount,
            badgeColor: AppColors.onSurface,
            onTap: () => _navigateOrdersWithFilter(OrderStatus.shipped),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniStageTile(
                  label: '4. Đã Giao (Delivered)',
                  count: deliveredCount,
                  accent: AppColors.emerald,
                  bg: AppColors.emeraldBg,
                  onTap: () => _navigateOrdersWithFilter(OrderStatus.delivered),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStageTile(
                  label: '5. Hoàn Tất Đối Soát',
                  count: completedCount,
                  accent: AppColors.navyPrimary,
                  bg: AppColors.surfaceLow,
                  onTap: () => _navigateOrdersWithFilter(OrderStatus.completed),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tổng đơn kỳ này: ${orders.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  'Đã huỷ: $canceledCount đơn',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: canceledCount > 0
                        ? AppColors.crimson
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBestSellersCard(
    List<Order> orders,
    List<SellerStockItem> allProducts,
  ) {
    final productStats = <String, ({int count, num revenue})>{};
    for (final o in orders) {
      if (RevenueCalculator.isValidRevenueOrder(o) &&
          o.firstItemName.isNotEmpty) {
        final prev = productStats[o.firstItemName];
        final net = RevenueCalculator.orderNetRevenue(o);
        productStats[o.firstItemName] = (
          count: (prev?.count ?? 0) + 1,
          revenue: (prev?.revenue ?? 0) + net,
        );
      }
    }
    final topList = (productStats.entries.toList()
          ..sort((a, b) => b.value.count.compareTo(a.value.count)))
        .take(5)
        .toList();
    final productByName = {for (final p in allProducts) p.productName: p};

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _stitchCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.flameSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  size: 18,
                  color: AppColors.flame,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Sản Phẩm Đặt Mua Nhiều Nhất',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/seller/products'),
                child: const Text(
                  'Quản lý SP →',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (topList.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Chưa có đơn hàng nào trong khoảng thời gian này.',
                  style: TextStyle(color: AppColors.outline, fontSize: 13),
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    color: AppColors.surfaceLow,
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 34,
                          child: Text(
                            '#',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'SẢN PHẨM / SKU',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Text(
                          'ĐƠN / DOANH THU',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (int idx = 0; idx < topList.length; idx++) ...[
                    if (idx > 0)
                      const Divider(height: 1, color: AppColors.line),
                    Builder(
                      builder: (_) {
                        final entry = topList[idx];
                        final matched = productByName[entry.key];
                        final isTop = idx == 0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isTop
                                      ? AppColors.navyPrimary
                                      : AppColors.surfaceLow,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  '${idx + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: isTop
                                        ? Colors.white
                                        : AppColors.navyPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.key,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    if (matched != null)
                                      Text(
                                        'SKU: ${matched.sku} · Tồn: ${matched.stockAvailable}',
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
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  adminPillBadge(
                                    '${entry.value.count} đơn',
                                    fg: AppColors.navyPrimary,
                                    bg: AppColors.surfaceLow,
                                    borderColor: AppColors.line,
                                    fontSize: 11.5,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    formatPrice(entry.value.revenue),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.flame,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUrgentAlertsCard(
    List<SellerStockItem> allProducts,
    List<Order> allOrders,
  ) {
    final lowStockItems = allProducts
        .where((p) => p.stockAvailable <= 5)
        .toList()
      ..sort((a, b) => a.stockAvailable.compareTo(b.stockAvailable));
    final pendingOrders = allOrders
        .where((o) =>
            o.status == OrderStatus.pending || o.awaitingTransfer)
        .take(4)
        .toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _stitchCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.crimsonBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: AppColors.crimson,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Cảnh Báo Tồn Kho & Đơn Chờ Duyệt',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/seller/inventory'),
                child: const Text(
                  'Xem kho →',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'TỒN KHO THẤP (≤ 5)',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.outline,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 8),
          if (lowStockItems.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.emeraldBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Tất cả mặt hàng đều có tồn kho an toàn (> 5).',
                style: TextStyle(
                  color: AppColors.emerald,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            for (final item in lowStockItems.take(4)) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            'SKU: ${item.sku} · ${formatPrice(item.price)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    adminPillBadge(
                      item.stockAvailable <= 0
                          ? 'HẾT HÀNG'
                          : 'Còn ${item.stockAvailable}',
                      fg: item.stockAvailable <= 0
                          ? AppColors.crimson
                          : AppColors.amberWarn,
                      bg: item.stockAvailable <= 0
                          ? AppColors.crimsonBg
                          : AppColors.amberBg,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ],
                ),
              ),
            ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ĐƠN HÀNG CHỜ DUYỆT / CHỜ CK',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.outline,
                  letterSpacing: 0.7,
                ),
              ),
              TextButton(
                onPressed: () => _navigateOrdersWithFilter(OrderStatus.pending),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Xem tất cả →',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (pendingOrders.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Không có đơn hàng nào đang chờ duyệt.',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 12.5,
                ),
              ),
            )
          else
            for (final order in pendingOrders) ...[
              InkWell(
                onTap: () => _navigateOrdersWithFilter(OrderStatus.pending),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '#${order.shortCode}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: AppColors.navyPrimary,
                                  ),
                                ),
                                adminPillBadge(
                                  order.status.label,
                                  fg: _statusMeta[order.status]!.fg,
                                  bg: _statusMeta[order.status]!.bg,
                                  fontSize: 10.5,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${order.shipping.receiverName} · ${order.firstItemName.isNotEmpty ? order.firstItemName : '${order.itemCount} sản phẩm'}',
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
                      const SizedBox(width: 8),
                      Text(
                        formatPrice(order.total),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: AppColors.flame,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}
