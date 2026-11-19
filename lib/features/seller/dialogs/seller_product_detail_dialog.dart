// lib/features/seller/dialogs/seller_product_detail_dialog.dart
// Hộp thoại xem chi tiết sản phẩm (album ảnh, thông số kỹ thuật, biến thể & tồn kho).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/app_product_image.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../repositories/seller_repository.dart';
import '../../catalog/catalog_providers.dart';
import '../widgets/seller_shared.dart';
import 'seller_product_form_dialog.dart';

/// Modal xem chi tiết sản phẩm dành cho Người bán & Admin.
class SellerProductDetailDialog extends ConsumerStatefulWidget {
  const SellerProductDetailDialog({
    super.key,
    required this.item,
    required this.soldCount,
  });

  final SellerStockItem item;
  final int soldCount;

  @override
  ConsumerState<SellerProductDetailDialog> createState() =>
      _SellerProductDetailDialogState();
}

class _SellerProductDetailDialogState
    extends ConsumerState<SellerProductDetailDialog> {
  int _selectedImgIdx = 0;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final moneyFmt = NumberFormat('#,###', 'vi_VN');
    final categories = ref.watch(categoriesProvider).value ?? [];
    final catName = categories
            .where((c) => c.id == item.categoryId)
            .map((c) => c.name)
            .firstOrNull ??
        item.categoryId;
    final specsAsync = ref.watch(productSpecsProvider(item.productId));

    final gallery = <String>[
      if (item.imageData != null && item.imageData!.trim().isNotEmpty)
        item.imageData!,
      for (final img in item.images)
        if (img.trim().isNotEmpty && img != item.imageData) img,
    ];
    final activeImg =
        gallery.isEmpty ? null : gallery[_selectedImgIdx.clamp(0, gallery.length - 1)];
    final range = item.priceRange;
    final priceText = range.minPrice == range.maxPrice
        ? '${moneyFmt.format(range.minPrice)}đ'
        : '${moneyFmt.format(range.minPrice)}đ – ${moneyFmt.format(range.maxPrice)}đ';

    final isCompact = MediaQuery.sizeOf(context).width < 600;
    return Dialog(
      insetPadding: isCompact
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 18)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 740),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                isCompact ? 16 : 22,
                isCompact ? 12 : 16,
                12,
                isCompact ? 10 : 12,
              ),
              child: Row(
                children: [
                  const Icon(Icons.inventory_2_rounded, color: AppColors.navyPrimary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.productName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isCompact ? 16 : 18,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isCompact ? 16 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (_, c) {
                        final isNarrow = c.maxWidth < 580;
                        final dim = isNarrow ? 220.0 : 250.0;
                        final galleryPane = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: AppProductImage(
                                image: activeImg,
                                width: dim,
                                height: dim,
                                borderRadius: BorderRadius.circular(12),
                                borderColor: const Color(0xFFE2E8F0),
                                backgroundColor: const Color(0xFFF1F5F9),
                                fallbackIconSize: 54,
                              ),
                            ),
                            if (gallery.length > 1) ...[
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 54,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: gallery.length,
                                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                                  itemBuilder: (_, idx) => InkWell(
                                    onTap: () => setState(() => _selectedImgIdx = idx),
                                    borderRadius: BorderRadius.circular(8),
                                    child: AppProductImage(
                                      image: gallery[idx],
                                      width: 52,
                                      height: 52,
                                      borderRadius: BorderRadius.circular(8),
                                      borderColor: _selectedImgIdx == idx
                                          ? AppColors.brand600
                                          : const Color(0xFFE2E8F0),
                                      backgroundColor: const Color(0xFFF1F5F9),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );

                        final infoPane = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                SellerStatusPill(
                                  label: item.isAvailable ? 'Đang mở bán' : 'Đang tạm ẩn',
                                  bgColor: item.isAvailable
                                      ? const Color(0xFFD1FAE5)
                                      : const Color(0xFFF1F5F9),
                                  fgColor: item.isAvailable
                                      ? const Color(0xFF059669)
                                      : const Color(0xFF64748B),
                                ),
                                SellerStatusPill(
                                  label: catName,
                                  bgColor: const Color(0xFFEFF6FF),
                                  fgColor: AppColors.brand600,
                                ),
                                InkWell(
                                  onTap: () {
                                    Clipboard.setData(ClipboardData(text: item.sku));
                                    AppFeedback.showSnackBar(
                                      context,
                                      'Đã sao chép SKU ${item.sku}',
                                    );
                                  },
                                  child: SellerStatusPill(
                                    label: 'SKU: ${item.sku.isNotEmpty ? item.sku : '—'}',
                                    icon: Icons.copy_rounded,
                                    bgColor: const Color(0xFFF8FAFC),
                                    fgColor: const Color(0xFF334155),
                                    borderColor: const Color(0xFFE2E8F0),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              priceText,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.flame,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              children: [
                                _MiniStat('Tồn thực tế', '${item.stockOnHand}', const Color(0xFF0F172A)),
                                _MiniStat('Đang giữ chỗ', '${item.stockReserved}', const Color(0xFFD97706)),
                                _MiniStat('Khả dụng', '${item.stockAvailable}', const Color(0xFF059669)),
                                _MiniStat('Đã bán', '${widget.soldCount}', AppColors.brand600),
                              ],
                            ),
                            if (item.description != null &&
                                item.description!.trim().isNotEmpty) ...[
                              const SizedBox(height: 16),
                              const Text(
                                'Mô tả sản phẩm',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.description!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF475569),
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ],
                        );

                        if (isNarrow) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [galleryPane, const SizedBox(height: 16), infoPane],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 260, child: galleryPane),
                            const SizedBox(width: 22),
                            Expanded(child: infoPane),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Thông số kỹ thuật',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    specsAsync.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.all(12),
                        child: LinearProgressIndicator(),
                      ),
                      error: (_, __) => const Text(
                        'Không tải được thông số.',
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                      data: (specs) {
                        if (specs.isEmpty) {
                          return const Text(
                            'Chưa cập nhật thông số kỹ thuật.',
                            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                          );
                        }
                        return Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Table(
                            border: const TableBorder.symmetric(
                              inside: BorderSide(color: Color(0xFFF1F5F9)),
                            ),
                            columnWidths: const {
                              0: FlexColumnWidth(1.2),
                              1: FlexColumnWidth(2.0),
                            },
                            children: [
                              for (final s in specs)
                                TableRow(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 10),
                                      child: Text(
                                        specKeyLabels[s.key] ?? s.key,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 10),
                                      child: Text(
                                        s.value,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                    if (item.options.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text(
                        'Biến thể / Tuỳ chọn',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      for (final opt in item.options) ...[
                        Text(
                          opt.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final c in opt.choices)
                              Chip(
                                backgroundColor: const Color(0xFFF8FAFC),
                                side: const BorderSide(color: Color(0xFFE2E8F0)),
                                label: Text(
                                  c.priceDiff == 0
                                      ? c.label
                                      : '${c.label} (${c.priceDiff > 0 ? '+' : ''}${moneyFmt.format(c.priceDiff)}đ)',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 16 : 22,
                vertical: isCompact ? 12 : 14,
              ),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Đóng'),
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Chỉnh sửa sản phẩm này'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        showDialog<void>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => SellerProductFormDialog(item: item),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
          Text(
            value,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}
