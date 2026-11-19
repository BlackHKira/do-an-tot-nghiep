// lib/features/seller/widgets/seller_movements_tab.dart
// Tab Lịch sử phiếu nhập/xuất kho (stock_movements) trong Quản lý Tồn kho Seller.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/csv_exporter.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../models/stock_movement.dart';
import '../../../repositories/seller_repository.dart';
import '../seller_providers.dart';
import 'seller_shared.dart';

class SellerMovementsTab extends ConsumerStatefulWidget {
  const SellerMovementsTab({
    super.key,
    required this.allItems,
    required this.isMobile,
  });

  final List<SellerStockItem> allItems;
  final bool isMobile;

  @override
  ConsumerState<SellerMovementsTab> createState() => _SellerMovementsTabState();
}

class _SellerMovementsTabState extends ConsumerState<SellerMovementsTab> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _typeFilter = 'all';
  String _searchQuery = '';
  int _page = 1;

  static const int _pageSize = 20;
  static const Map<String, Set<String>> _typeFilterMap = {
    'purchase': {'purchase'},
    'sale': {'sale_online', 'order_confirm'},
    'reserve': {'reserve', 'release'},
    'return': {'return'},
    'adjustment': {'adjustment', 'audit_override'},
  };

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportCsv(
    List<StockMovement> movements,
    Map<String, SellerStockItem> productMap,
  ) async {
    final nowStr = DateFormat('ddMMyyyy_HHmm').format(DateTime.now());
    final filename = 'lich_su_nhap_xuat_kho_$nowStr.csv';
    final timeFmt = DateFormat('dd/MM/yyyy HH:mm');
    final downloaded = await CsvExporter.exportCsv(
      filename: filename,
      headers: const [
        'Thời gian',
        'Mã SKU',
        'Tên sản phẩm',
        'Mã định danh SP',
        'Loại phiếu',
        'Biến động số lượng',
        'Lý do / Ghi chú',
        'Người tạo (Actor UID)',
      ],
      rows: movements.map((m) {
        final item = productMap[m.productId];
        return [
          m.createdAt != null ? timeFmt.format(m.createdAt!) : '—',
          item?.sku ?? '',
          item?.productName ?? m.productId,
          m.productId,
          m.typeLabel,
          m.quantity > 0 ? '+${m.quantity}' : '${m.quantity}',
          m.reason,
          m.actorId,
        ];
      }).toList(),
    );
    if (!mounted) return;
    AppFeedback.showSnackBar(
      context,
      downloaded
          ? 'Đã xuất file "$filename" (${movements.length} phiếu kho) thành công!'
          : 'Đã sao chép ${movements.length} phiếu kho (CSV) vào bộ nhớ tạm!',
      backgroundColor: const Color(0xFF15803D),
    );
  }

  @override
  Widget build(BuildContext context) {
    final movementsAsync = ref.watch(stockMovementsStreamProvider);
    final productMap = {for (final i in widget.allItems) i.productId: i};

    return movementsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(40),
        child: AppLoadingState(),
      ),
      error: (e, _) => AppErrorState(message: 'Lỗi tải phiếu kho: $e'),
      data: (movements) {
        if (movements.isEmpty) {
          return const AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Chưa có phiếu nhập/xuất kho nào',
            subtitle:
                'Các biến động nhập kho, giữ chỗ và xuất đơn hàng sẽ hiển thị tại đây.',
          );
        }

        final filtered = movements.where((m) {
          if (_typeFilter != 'all') {
            final allowed = _typeFilterMap[_typeFilter];
            if (allowed != null && !allowed.contains(m.type)) return false;
          }
          final item = productMap[m.productId];
          return matchesSellerQuery(_searchQuery, [
            item?.productName ?? '',
            item?.sku ?? '',
            m.productId,
            m.reason,
            m.referenceId ?? '',
          ]);
        }).toList();

        final slice = AppPaginationBar.slice(
          filtered,
          page: _page,
          pageSize: _pageSize,
        );
        final timeFmt = DateFormat('dd/MM/yyyy HH:mm');
        final filterChips = [
          ('all', 'Tất cả (${movements.length})'),
          ('purchase', 'Nhập kho (+)'),
          ('sale', 'Xuất bán đơn hàng'),
          ('reserve', 'Giữ chỗ / Huỷ giữ chỗ'),
          ('return', 'Hoàn trả kho'),
          ('adjustment', 'Điều chỉnh / Kiểm kê'),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
                boxShadow: AppTokens.cardShadows,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: widget.isMobile ? double.infinity : 420,
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (val) {
                            _debounce?.cancel();
                            _debounce = Timer(
                              const Duration(milliseconds: 250),
                              () {
                                if (!mounted) return;
                                setState(() {
                                  _searchQuery = val;
                                  _page = 1;
                                });
                              },
                            );
                          },
                          decoration: InputDecoration(
                            hintText: 'Tìm theo tên SP, SKU hoặc lý do phiếu kho...',
                            prefixIcon:
                                const Icon(Icons.search, color: AppColors.navyPrimary),
                            isDense: true,
                            filled: true,
                            fillColor: AppColors.surfaceLow,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: AppColors.line),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: AppColors.line),
                            ),
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _exportCsv(filtered, productMap),
                        icon: const Icon(Icons.download_rounded, size: 17),
                        label: Text('Xuất Excel / CSV (${filtered.length} phiếu)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.emerald,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in filterChips)
                        AppFilterChip(
                          label: entry.$2,
                          isSelected: _typeFilter == entry.$1,
                          onTap: () => setState(() {
                            _typeFilter = entry.$1;
                            _page = 1;
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (slice.items.isEmpty)
              const AppEmptyState(
                icon: Icons.filter_alt_off_rounded,
                title: 'Không tìm thấy phiếu nhập/xuất nào khớp với bộ lọc.',
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final useMobileCards =
                            widget.isMobile || constraints.maxWidth < 760;
                        if (useMobileCards) {
                          return ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(12),
                            itemCount: slice.items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, idx) => _buildMobileCard(
                              slice.items[idx],
                              productMap[slice.items[idx].productId],
                              timeFmt,
                            ),
                          );
                        }
                        return SellerResponsiveTable(
                          minWidth: 880,
                          columnWidths: const {
                            0: FlexColumnWidth(1.3),
                            1: FlexColumnWidth(2.2),
                            2: FlexColumnWidth(1.5),
                            3: FlexColumnWidth(1.0),
                            4: FlexColumnWidth(2.4),
                          },
                          rows: [
                            TableRow(
                              decoration: const BoxDecoration(
                                color: AppColors.surfaceLow,
                                border: Border(
                                  bottom: BorderSide(color: AppColors.line),
                                ),
                              ),
                              children: [
                                sellerTableHeaderCell('Thời gian'),
                                sellerTableHeaderCell('Sản phẩm'),
                                sellerTableHeaderCell('Loại phiếu'),
                                sellerTableHeaderCell('Biến động'),
                                sellerTableHeaderCell('Lý do / Ghi chú'),
                              ],
                            ),
                            for (final m in slice.items)
                              _buildRow(m, productMap[m.productId], timeFmt),
                          ],
                        );
                      },
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF8FAFC),
                        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                      ),
                      child: AppPaginationBar(
                        currentPage: slice.currentPage,
                        totalPages: slice.totalPages,
                        totalItems: filtered.length,
                        startIndex: slice.startIndex,
                        endIndex: slice.endIndex,
                        itemLabel: 'phiếu',
                        showPageNumbers: true,
                        onPageChanged: (p) => setState(() => _page = p),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildMobileCard(
    StockMovement m,
    SellerStockItem? item,
    DateFormat timeFmt,
  ) {
    final isPositive = m.quantity > 0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  m.createdAt != null ? timeFmt.format(m.createdAt!) : '—',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                isPositive ? '+${m.quantity}' : '${m.quantity}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: isPositive
                      ? const Color(0xFF059669)
                      : const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item?.productName ?? m.productId,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: Color(0xFF0F172A),
            ),
          ),
          if (item != null && item.sku.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              'SKU: ${item.sku}',
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SellerStatusPill(
                label: m.typeLabel,
                bgColor: Colors.white,
                fgColor: const Color(0xFF334155),
                borderColor: const Color(0xFFCBD5E1),
              ),
              Text(
                m.reason.isNotEmpty ? m.reason : '—',
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  TableRow _buildRow(StockMovement m, SellerStockItem? item, DateFormat timeFmt) {
    final isPositive = m.quantity > 0;
    return TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Text(
            m.createdAt != null ? timeFmt.format(m.createdAt!) : '—',
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item?.productName ?? m.productId,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              if (item != null && item.sku.isNotEmpty)
                Text(
                  'SKU: ${item.sku}',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SellerStatusPill(
              label: m.typeLabel,
              bgColor: const Color(0xFFF1F5F9),
              fgColor: const Color(0xFF334155),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Text(
            isPositive ? '+${m.quantity}' : '${m.quantity}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: isPositive
                  ? const Color(0xFF059669)
                  : const Color(0xFFDC2626),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Text(
            m.reason.isNotEmpty ? m.reason : '—',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
          ),
        ),
      ],
    );
  }
}
