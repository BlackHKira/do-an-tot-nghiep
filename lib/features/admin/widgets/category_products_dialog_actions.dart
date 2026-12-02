part of 'category_products_dialog.dart';

extension _CategoryProductsDialogActions on _CategoryProductsManagerDialogState {
  Future<void> _openBatchPriceDialog(List<SellerStockItem> catProducts) async {
    final targets =
        catProducts.where((p) => _selectedIds.contains(p.productId)).toList();
    if (targets.isEmpty) return;
    final priceCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: adminDialogTitle(
          Icons.price_change_outlined,
          AppColors.flame,
          'Cập nhật giá hàng loạt (${targets.length} SP)',
        ),
        content: adminDialogBody(
          maxWidth: 440,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Áp dụng đồng giá niêm yết mới cho ${targets.length} sản phẩm đang chọn trong "${widget.category.name}".',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [
                    ThousandsSeparatorInputFormatter(allowNegative: false),
                  ],
                  decoration: adminInputDecoration(
                    label: 'Đơn giá niêm yết mới (VNĐ) *',
                    hint: 'VD: 19.990.000',
                    suffixText: '₫',
                    isDense: true,
                  ),
                  validator: (v) {
                    final parsed =
                        num.tryParse((v ?? '').replaceAll('.', '').trim());
                    return (parsed == null || parsed < 0)
                        ? 'Vui lòng nhập giá hợp lệ (>= 0)'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: adminInputDecoration(
                    label: 'Lý do điều chỉnh hàng loạt (Audit Log)',
                    hint: 'VD: Chiến dịch đồng giá Flash Sale...',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(backgroundColor: AppColors.flame),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newPrice =
                  num.parse(priceCtrl.text.replaceAll('.', '').trim());
              final reason = reasonCtrl.text;
              Navigator.pop(ctx);
              _updateState(() => _isBusy = true);
              try {
                final (uid, email) =
                    await AdminRepository.readAdminActorFromRef(ref);
                final repo = ref.read(adminRepositoryProvider);
                for (final item in targets) {
                  await repo.quickUpdateProductPrice(
                    productId: item.productId,
                    productName: item.productName,
                    oldPrice: item.price,
                    newPrice: newPrice,
                    adminUid: uid,
                    adminEmail: email,
                    reason: reason,
                  );
                }
                ref.read(catalogRepositoryProvider).invalidateProductCache();
                if (mounted) {
                  _updateState(() => _selectedIds.clear());
                  AppFeedback.showSnackBar(
                    context,
                    'Đã cập nhật đồng giá ${formatPrice(newPrice)} cho ${targets.length} SP.',
                    backgroundColor: AppColors.emerald,
                  );
                }
              } catch (e) {
                if (mounted) {
                  AppFeedback.showSnackBar(context, 'Lỗi: $e', isError: true);
                }
              } finally {
                if (mounted) _updateState(() => _isBusy = false);
              }
            },
            child: const Text('Áp dụng giá mới'),
          ),
        ],
      ),
    ).whenComplete(() {
      priceCtrl.dispose();
      reasonCtrl.dispose();
    });
  }

  Future<void> _openQuickPriceDialog(SellerStockItem item) async {
    final priceCtrl = TextEditingController(text: formatThousands(item.price));
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: adminDialogTitle(
          Icons.sell_outlined,
          AppColors.navyPrimary,
          'Thay đổi giá nhanh',
        ),
        content: adminDialogBody(
          maxWidth: 420,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Giá hiện tại: ${formatPrice(item.price)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [
                    ThousandsSeparatorInputFormatter(allowNegative: false),
                  ],
                  decoration: adminInputDecoration(
                    label: 'Đơn giá niêm yết mới (VNĐ) *',
                    suffixText: '₫',
                    isDense: true,
                  ),
                  validator: (v) {
                    final parsed =
                        num.tryParse((v ?? '').replaceAll('.', '').trim());
                    return (parsed == null || parsed < 0)
                        ? 'Vui lòng nhập giá hợp lệ (>= 0)'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: adminInputDecoration(
                    label: 'Lý do thay đổi giá (ghi Audit Log)',
                    hint: 'VD: Điều chỉnh giá khuyến mãi cuối tuần...',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newPrice =
                  num.parse(priceCtrl.text.replaceAll('.', '').trim());
              final reason = reasonCtrl.text;
              Navigator.pop(ctx);
              await runAdminActorAction<void>(
                ref: ref,
                context: context,
                errorPrefix: 'Lỗi cập nhật giá',
                successMessage:
                    'Đã cập nhật giá "${item.productName}" thành ${formatPrice(newPrice)}.',
                action: (uid, email) async {
                  await ref.read(adminRepositoryProvider).quickUpdateProductPrice(
                        productId: item.productId,
                        productName: item.productName,
                        oldPrice: item.price,
                        newPrice: newPrice,
                        adminUid: uid,
                        adminEmail: email,
                        reason: reason,
                      );
                  ref.read(catalogRepositoryProvider).invalidateProductCache();
                },
              );
            },
            child: const Text('Lưu giá mới'),
          ),
        ],
      ),
    ).whenComplete(() {
      priceCtrl.dispose();
      reasonCtrl.dispose();
    });
  }

  Future<void> _openMoveCategoryDialog({
    required List<String> productIds,
    required List<Category> allCategories,
    String? singleProductName,
  }) async {
    final targets =
        allCategories.where((c) => c.id != widget.category.id).toList();
    if (targets.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Chưa có danh mục khác để chuyển sang.',
        backgroundColor: AppColors.inverseSurface,
      );
      return;
    }
    String targetId = targets.first.id;
    final reasonCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          surfaceTintColor: Colors.transparent,
          insetPadding: adminDialogInsetPadding(ctx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: adminDialogTitle(
            Icons.drive_file_move_outlined,
            AppColors.navyPrimary,
            'Chuyển danh mục sản phẩm',
          ),
          content: adminDialogBody(
            maxWidth: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  singleProductName != null
                      ? 'Chuyển "$singleProductName" sang danh mục khác:'
                      : 'Chuyển ${productIds.length} sản phẩm đã chọn sang danh mục khác:',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: targetId,
                  isExpanded: true,
                  decoration: adminInputDecoration(
                    label: 'Danh mục đích *',
                    isDense: true,
                  ),
                  items: targets
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => targetId = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: adminInputDecoration(
                    label: 'Lý do chuyển danh mục (ghi Audit Log)',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Huỷ'),
            ),
            ElevatedButton(
              style: adminPrimaryButtonStyle(),
              onPressed: () async {
                final targetName =
                    targets.firstWhere((c) => c.id == targetId).name;
                final reason = reasonCtrl.text;
                Navigator.pop(ctx);
                _updateState(() => _isBusy = true);
                try {
                  final (uid, email) =
                      await AdminRepository.readAdminActorFromRef(ref);
                  final moved = await ref
                      .read(adminRepositoryProvider)
                      .moveSelectedProductsCategory(
                        productIds: productIds,
                        targetCategoryId: targetId,
                        targetCategoryName: targetName,
                        adminUid: uid,
                        adminEmail: email,
                        reason: reason,
                      );
                  ref.read(catalogRepositoryProvider).invalidateProductCache();
                  _updateState(() => _selectedIds.clear());
                  if (mounted) {
                    AppFeedback.showSnackBar(
                      context,
                      'Đã chuyển $moved SP sang "$targetName".',
                      backgroundColor: AppColors.emerald,
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    AppFeedback.showSnackBar(context, 'Lỗi: $e', isError: true);
                  }
                } finally {
                  if (mounted) _updateState(() => _isBusy = false);
                }
              },
              child: const Text('Chuyển ngay'),
            ),
          ],
        ),
      ),
    ).whenComplete(reasonCtrl.dispose);
  }

  Future<void> _confirmDeleteProduct(SellerStockItem item) async {
    final hasReserved = item.stockReserved > 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: adminDialogTitle(
          Icons.warning_amber_rounded,
          AppColors.crimson,
          'Xoá vĩnh viễn sản phẩm',
          fontSize: 18,
        ),
        content: adminDialogBody(
          maxWidth: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn có chắc muốn xoá "${item.productName}" (SKU: ${item.sku.isNotEmpty ? item.sku : item.productId})?',
                style: const TextStyle(fontSize: 14, color: AppColors.onSurface),
              ),
              if (hasReserved) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.crimsonBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '⛔ Sản phẩm đang có ${item.stockReserved} mặt hàng giữ chỗ trong đơn chưa hoàn tất. Không thể xoá — hãy dùng "Tạm ẩn".',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.onCrimsonBg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(backgroundColor: AppColors.crimson),
            onPressed: hasReserved ? null : () => Navigator.pop(ctx, true),
            child: const Text('Xoá vĩnh viễn'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await runAdminActorAction<void>(
      ref: ref,
      context: context,
      errorPrefix: 'Lỗi xoá sản phẩm',
      successMessage: 'Đã xoá sản phẩm "${item.productName}".',
      successColor: AppColors.crimson,
      action: (uid, email) async {
        await ref.read(sellerRepositoryProvider).deleteProduct(
              item: item,
              adminUid: uid,
              adminEmail: email,
            );
        ref.read(catalogRepositoryProvider).invalidateProductCache();
        _updateState(() => _selectedIds.remove(item.productId));
      },
    );
  }

}
