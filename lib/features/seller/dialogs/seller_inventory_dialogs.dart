// lib/features/seller/dialogs/seller_inventory_dialogs.dart
// Các hộp thoại thao tác tồn kho: Điều chỉnh 1 mã, Bù nhanh hàng sắp hết, Nhập CSV.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/file_picker.dart';
import '../../../core/firebase_providers.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../repositories/seller_repository.dart';
import '../seller_providers.dart';
import '../widgets/seller_shared.dart';

/// Hộp thoại điều chỉnh nhập / xuất kho cho một sản phẩm.
Future<void> showSellerStockAdjustmentDialog({
  required BuildContext context,
  required WidgetRef ref,
  required SellerStockItem item,
}) async {
  final qtyCtrl = TextEditingController(text: '10');
  final reasonCtrl = TextEditingController(text: 'Nhập thêm hàng từ nhà cung cấp');
  bool isAdding = true;
  bool isSaving = false;
  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final isCompact = MediaQuery.sizeOf(ctx).width < 600;
        return AlertDialog(
          insetPadding: isCompact
              ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text('Điều chỉnh kho: ${item.productName}'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceAround,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          _StockMetricMini('Tồn thực tế', '${item.stockOnHand}', const Color(0xFF0F172A)),
                          _StockMetricMini('Đang giữ chỗ', '${item.stockReserved}', const Color(0xFFD97706)),
                          _StockMetricMini('Khả dụng bán', '${item.stockAvailable}', const Color(0xFF16A34A)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Loại điều chỉnh',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    const SizedBox(height: 8),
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
                              : (_) => setModalState(() {
                                    isAdding = true;
                                    reasonCtrl.text = 'Nhập thêm hàng từ nhà cung cấp';
                                  }),
                        ),
                        ChoiceChip(
                          label: const Text('Xuất / Hao hụt (-)'),
                          selected: !isAdding,
                          selectedColor: const Color(0xFFFEE2E2),
                          onSelected: isSaving
                              ? null
                              : (_) => setModalState(() {
                                    isAdding = false;
                                    reasonCtrl.text = 'Kiểm kê / Hao hụt kho';
                                  }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Số lượng ${isAdding ? 'nhập thêm' : 'giảm bớt'} *',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n <= 0) return 'Vui lòng nhập số > 0';
                        if (!isAdding && item.stockOnHand - n < item.stockReserved) {
                          return 'Không thể giảm dưới mức đang giữ chỗ (${item.stockReserved})';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final preset in [5, 10, 20, 50, 100])
                          ActionChip(
                            label: Text('${isAdding ? '+' : '-'}$preset'),
                            onPressed: isSaving
                                ? null
                                : () => setModalState(() => qtyCtrl.text = '$preset'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: reasonCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Lý do nhập/xuất kho *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Vui lòng nhập lý do' : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Hủy bỏ'),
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
                      if (!formKey.currentState!.validate()) return;
                      final qty = int.parse(qtyCtrl.text.trim());
                      final delta = isAdding ? qty : -qty;
                      final staffUid =
                          ref.read(firebaseAuthProvider).currentUser?.uid ?? '';
                      setModalState(() => isSaving = true);
                      try {
                        await ref.read(sellerRepositoryProvider).adjustStock(
                              productId: item.productId,
                              deltaQuantity: delta,
                              reason: reasonCtrl.text.trim(),
                              staffUid: staffUid,
                            );
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                        if (context.mounted) {
                          AppFeedback.showSnackBar(
                            context,
                            'Đã cập nhật tồn kho thành công!',
                          );
                        }
                      } catch (e) {
                        setModalState(() => isSaving = false);
                        if (context.mounted) {
                          AppFeedback.showSnackBar(context, 'Lỗi: $e', isError: true);
                        }
                      }
                    },
              child: const Text('Lưu thay đổi'),
            ),
          ],
        );
      },
    ),
  );
  qtyCtrl.dispose();
  reasonCtrl.dispose();
}

/// Hộp thoại 1-Click bù nhanh toàn bộ sản phẩm hết hàng / sắp hết (<= 5).
Future<void> showSellerAutoRestockDialog({
  required BuildContext context,
  required WidgetRef ref,
  required List<SellerStockItem> lowOrOutItems,
}) async {
  if (lowOrOutItems.isEmpty) {
    AppFeedback.showSnackBar(
      context,
      'Tất cả mặt hàng trong kho đều đang đủ hàng (> 5)!',
      backgroundColor: AppColors.brand600,
    );
    return;
  }

  final qtyCtrl = TextEditingController(text: '20');
  final reasonCtrl = TextEditingController(
    text: 'Bù hàng tự động cho nhóm hết/sắp hết kho',
  );
  bool restockToTarget = true;
  bool isSaving = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final inputQty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
        final planned = <({SellerStockItem item, int delta})>[];
        for (final item in lowOrOutItems) {
          final delta =
              restockToTarget ? (inputQty - item.stockAvailable) : inputQty;
          if (delta > 0) planned.add((item: item, delta: delta));
        }

        final isCompact = MediaQuery.sizeOf(ctx).width < 600;
        return AlertDialog(
          insetPadding: isCompact
              ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Row(
            children: [
              const Icon(Icons.flash_on_rounded, color: Color(0xFFD97706)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bù nhanh ${lowOrOutItems.length} sản phẩm hết / sắp hết',
                  style: TextStyle(
                    fontSize: isCompact ? 16 : 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text(
                          'Nâng lên định mức an toàn (VD: đủ 20 cái/mã)',
                          softWrap: true,
                        ),
                        selected: restockToTarget,
                        onSelected: isSaving
                            ? null
                            : (_) => setModalState(() => restockToTarget = true),
                      ),
                      ChoiceChip(
                        label: const Text(
                          'Cộng thêm số lượng cố định (+N cái/mã)',
                          softWrap: true,
                        ),
                        selected: !restockToTarget,
                        onSelected: isSaving
                            ? null
                            : (_) => setModalState(() => restockToTarget = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (_) {
                      final qtyField = TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: restockToTarget
                              ? 'Mức khả dụng mục tiêu'
                              : 'Số lượng cộng thêm mỗi mã',
                          border: const OutlineInputBorder(),
                        ),
                      );
                      final presetChips = Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (final preset in [10, 15, 20, 30, 50])
                            ActionChip(
                              label: Text('$preset'),
                              onPressed: isSaving
                                  ? null
                                  : () => setModalState(() => qtyCtrl.text = '$preset'),
                            ),
                        ],
                      );
                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            qtyField,
                            const SizedBox(height: 8),
                            presetChips,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: qtyField),
                          const SizedBox(width: 8),
                          presetChips,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ghi chú phiếu nhập kho hàng loạt *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Dự kiến bù ${planned.length} / ${lowOrOutItems.length} mã:',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: planned.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: Text(
                              'Không có mã nào cần bù thêm ở mức số lượng hiện tại.',
                              style: TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: planned.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, idx) {
                              final row = planned[idx];
                              return ListTile(
                                dense: true,
                                title: Text(
                                  row.item.productName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                subtitle: Text(
                                  'SKU: ${row.item.sku} • Khả dụng hiện tại: ${row.item.stockAvailable}',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                trailing: Text(
                                  '+${row.delta}',
                                  style: const TextStyle(
                                    color: Color(0xFF16A34A),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Huỷ'),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text('Xác nhận nhập bù (${planned.length})'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
              ),
              onPressed: isSaving || planned.isEmpty
                  ? null
                  : () async {
                      final reason = reasonCtrl.text.trim().isEmpty
                          ? 'Bù hàng tự động'
                          : reasonCtrl.text.trim();
                      final staffUid =
                          ref.read(firebaseAuthProvider).currentUser?.uid ?? '';
                      setModalState(() => isSaving = true);
                      try {
                        final updated =
                            await ref.read(sellerRepositoryProvider).batchAdjustStock(
                                  items: planned
                                      .map((p) => (
                                            productId: p.item.productId,
                                            deltaQuantity: p.delta,
                                            customReason: null,
                                          ))
                                      .toList(),
                                  defaultReason: reason,
                                  staffUid: staffUid,
                                );
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                        if (context.mounted) {
                          AppFeedback.showSnackBar(
                            context,
                            'Đã nhập bù nhanh $updated sản phẩm thành công!',
                          );
                        }
                      } catch (e) {
                        setModalState(() => isSaving = false);
                        if (context.mounted) {
                          AppFeedback.showSnackBar(
                            context,
                            'Lỗi bù hàng: $e',
                            isError: true,
                          );
                        }
                      }
                    },
            ),
          ],
        );
      },
    ),
  );
  qtyCtrl.dispose();
  reasonCtrl.dispose();
}

/// Hộp thoại nhập kho hàng loạt từ Excel / CSV.
Future<void> showSellerInventoryCsvImportDialog({
  required BuildContext context,
  required WidgetRef ref,
  required List<SellerStockItem> allItems,
}) async {
  final skuMap = <String, SellerStockItem>{};
  for (final item in allItems) {
    if (item.sku.trim().isNotEmpty) {
      skuMap[item.sku.trim().toLowerCase()] = item;
    }
    skuMap[item.productId.trim().toLowerCase()] = item;
  }

  final sampleLines = allItems
      .take(3)
      .map((i) => '${i.sku.isNotEmpty ? i.sku : i.productId}, 15, Nhập lô hàng mới')
      .join('\n');

  final csvCtrl = TextEditingController(text: sampleLines);
  final defaultReasonCtrl = TextEditingController(
    text: 'Nhập kho theo bảng kê CSV/Excel',
  );
  bool isImporting = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final lines = csvCtrl.text
            .split(RegExp(r'\r?\n'))
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty)
            .toList();

        final matched = <({SellerStockItem item, int qty, String? note})>[];
        final unmatched = <String>[];

        for (int i = 0; i < lines.length; i++) {
          final parts =
              lines[i].split(RegExp(r'[,;\t]')).map((s) => s.trim()).toList();
          if (parts.length < 2) {
            unmatched.add('${lines[i]} (Thiếu cột số lượng)');
            continue;
          }
          final col0 = parts[0].replaceAll('"', '').trim().toLowerCase();
          final col1 = parts[1].replaceAll('"', '').trim();
          final qty = int.tryParse(col1);
          if (i == 0 &&
              qty == null &&
              (col0.contains('sku') || col0.contains('mã') || col0.contains('ma'))) {
            continue;
          }
          final found = skuMap[col0];
          if (found == null) {
            unmatched.add('${parts[0]} (Không tìm thấy SKU/ID)');
          } else if (qty == null || qty == 0) {
            unmatched.add('${parts[0]} (Số lượng "${parts[1]}" không hợp lệ)');
          } else {
            final note = parts.length >= 3 ? parts.sublist(2).join(', ') : null;
            matched.add((item: found, qty: qty, note: note));
          }
        }

        final isCompact = MediaQuery.sizeOf(ctx).width < 600;
        return AlertDialog(
          insetPadding: isCompact
              ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Row(
            children: [
              const Icon(Icons.upload_file_rounded, color: AppColors.navyPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Nhập kho hàng loạt từ Excel / CSV',
                  style: TextStyle(
                    fontSize: isCompact ? 16 : 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 580,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Builder(
                    builder: (_) {
                      const helperText = Text(
                        'Định dạng mỗi dòng: SKU (hoặc ID), Số lượng (+/-), Ghi chú (tuỳ chọn)',
                        style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                      );
                      final pickBtn = OutlinedButton.icon(
                        onPressed: isImporting
                            ? null
                            : () async {
                                final content = await pickCsvOrTextFile();
                                if (content != null) {
                                  setModalState(() => csvCtrl.text = content);
                                }
                              },
                        icon: const Icon(Icons.folder_open_rounded, size: 17),
                        label: const Text('Chọn file CSV'),
                      );
                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            helperText,
                            const SizedBox(height: 8),
                            pickBtn,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          const Expanded(child: helperText),
                          const SizedBox(width: 8),
                          pickBtn,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: csvCtrl,
                    maxLines: 6,
                    onChanged: (_) => setModalState(() {}),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'SP-001, 20, Nhập lô mới',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: defaultReasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Lý do mặc định nếu dòng CSV không ghi chú',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      SellerStatusPill(
                        label: 'Hợp lệ: ${matched.length} dòng',
                        bgColor: AppColors.emeraldBg,
                        fgColor: AppColors.emerald,
                      ),
                      if (unmatched.isNotEmpty)
                        SellerStatusPill(
                          label: 'Lỗi/Bỏ qua: ${unmatched.length} dòng',
                          bgColor: AppColors.crimsonBg,
                          fgColor: AppColors.crimson,
                        ),
                    ],
                  ),
                  if (unmatched.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        unmatched.take(5).join('\n'),
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF991B1B)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isImporting ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Huỷ'),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.publish_rounded, size: 18),
              label: Text('Nhập kho (${matched.length} mã)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navyPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: isImporting || matched.isEmpty
                  ? null
                  : () async {
                      final defaultReason = defaultReasonCtrl.text.trim().isEmpty
                          ? 'Nhập kho CSV'
                          : defaultReasonCtrl.text.trim();
                      final staffUid =
                          ref.read(firebaseAuthProvider).currentUser?.uid ?? '';
                      setModalState(() => isImporting = true);
                      try {
                        final count =
                            await ref.read(sellerRepositoryProvider).batchAdjustStock(
                                  items: matched
                                      .map((m) => (
                                            productId: m.item.productId,
                                            deltaQuantity: m.qty,
                                            customReason: (m.note != null &&
                                                    m.note!.isNotEmpty)
                                                ? m.note
                                                : null,
                                          ))
                                      .toList(),
                                  defaultReason: defaultReason,
                                  staffUid: staffUid,
                                );
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                        if (context.mounted) {
                          AppFeedback.showSnackBar(
                            context,
                            'Đã nhập kho hàng loạt thành công ($count sản phẩm)!',
                          );
                        }
                      } catch (e) {
                        setModalState(() => isImporting = false);
                        if (context.mounted) {
                          AppFeedback.showSnackBar(
                            context,
                            'Lỗi nhập CSV: $e',
                            isError: true,
                          );
                        }
                      }
                    },
            ),
          ],
        );
      },
    ),
  );
  csvCtrl.dispose();
  defaultReasonCtrl.dispose();
}

class _StockMetricMini extends StatelessWidget {
  const _StockMetricMini(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color),
        ),
      ],
    );
  }
}
