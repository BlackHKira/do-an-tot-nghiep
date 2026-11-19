// lib/features/seller/dialogs/seller_quick_stock_dialog.dart
// Hộp thoại điều chỉnh kho nhanh (+/-) cho một sản phẩm (dùng chung cho Seller & Admin).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase_providers.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../repositories/seller_repository.dart';
import '../seller_providers.dart';

/// Mở dialog nhập/xuất kho nhanh cho [item].
void showSellerQuickStockDialog(
  BuildContext context,
  WidgetRef ref,
  SellerStockItem item,
) {
  final qtyCtrl = TextEditingController(text: '10');
  final reasonCtrl = TextEditingController(text: 'Nhập thêm hàng');
  bool isAdding = true;
  bool isSaving = false;

  showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final isCompact = MediaQuery.sizeOf(ctx).width < 600;
        return AlertDialog(
          insetPadding: isCompact
              ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text('Điều chỉnh kho: ${item.productName}'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceAround,
                      spacing: 10,
                      runSpacing: 6,
                      children: [
                        Text('Thực tế: ${item.stockOnHand}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          'Giữ chỗ: ${item.stockReserved}',
                          style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFFD97706)),
                        ),
                        Text(
                          'Khả dụng: ${item.stockAvailable}',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF16A34A)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Nhập kho (+)'),
                        selected: isAdding,
                        selectedColor: const Color(0xFFDCFCE7),
                        onSelected: isSaving
                            ? null
                            : (_) => setState(() {
                                  isAdding = true;
                                  reasonCtrl.text = 'Nhập thêm hàng';
                                }),
                      ),
                      ChoiceChip(
                        label: const Text('Xuất / Giảm (-)'),
                        selected: !isAdding,
                        selectedColor: const Color(0xFFFEE2E2),
                        onSelected: isSaving
                            ? null
                            : (_) => setState(() {
                                  isAdding = false;
                                  reasonCtrl.text = 'Kiểm kê / Hao hụt kho';
                                }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Số lượng điều chỉnh *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Lý do *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.navyPrimary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: isSaving
                ? null
                : () async {
                    final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                    if (qty <= 0) {
                      AppFeedback.showSnackBar(
                        context,
                        'Số lượng phải > 0',
                        isError: true,
                      );
                      return;
                    }
                    if (!isAdding && item.stockOnHand - qty < item.stockReserved) {
                      AppFeedback.showSnackBar(
                        context,
                        'Không thể giảm dưới mức đang giữ chỗ (${item.stockReserved})',
                        isError: true,
                      );
                      return;
                    }
                    final delta = isAdding ? qty : -qty;
                    final reason = reasonCtrl.text.trim().isEmpty
                        ? (isAdding ? 'Nhập kho nhanh' : 'Xuất kho nhanh')
                        : reasonCtrl.text.trim();
                    final staffUid =
                        ref.read(firebaseAuthProvider).currentUser?.uid ?? '';
                    setState(() => isSaving = true);
                    try {
                      await ref.read(sellerRepositoryProvider).adjustStock(
                            productId: item.productId,
                            deltaQuantity: delta,
                            reason: reason,
                            staffUid: staffUid,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        AppFeedback.showSnackBar(
                          context,
                          'Đã cập nhật tồn kho thành công!',
                        );
                      }
                    } catch (e) {
                      setState(() => isSaving = false);
                      if (context.mounted) {
                        AppFeedback.showSnackBar(
                          context,
                          'Lỗi điều chỉnh kho: $e',
                          isError: true,
                        );
                      }
                    }
                  },
            child: const Text('Lưu thay đổi'),
          ),
        ],
        );
      },
    ),
  ).then((_) {
    qtyCtrl.dispose();
    reasonCtrl.dispose();
  });
}
