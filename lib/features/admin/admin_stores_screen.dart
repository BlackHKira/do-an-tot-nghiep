// lib/features/admin/admin_stores_screen.dart
// Màn hình Quản lý Cửa hàng theo đặc tả §6.1:
// - Quyền 2: Xem thông tin tất cả cửa hàng
// - Quyền 3: Tạo/sửa/xóa/khôi phục cửa hàng (khi mở rộng)
// Mọi hành động đều ghi nhận vào audit_logs.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/store_item.dart';
import '../../repositories/admin_repository.dart';
import 'widgets/admin_ui_helpers.dart';

final allStoresStreamProvider = StreamProvider<List<StoreItem>>((ref) {
  return ref.watch(adminRepositoryProvider).allStoresStream();
});

class AdminStoresScreen extends ConsumerStatefulWidget {
  const AdminStoresScreen({super.key});

  @override
  ConsumerState<AdminStoresScreen> createState() => _AdminStoresScreenState();
}

class _AdminStoresScreenState extends ConsumerState<AdminStoresScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final storesAsync = ref.watch(allStoresStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: storesAsync.when(
        loading: () => const AppLoadingState(),
        error: (err, _) => AppErrorState(
          message: 'Không tải được danh sách cửa hàng: $err',
          onRetry: () => ref.invalidate(allStoresStreamProvider),
        ),
        data: (stores) {
          final totalCount = stores.length;
          final activeCount = stores.where((s) => !s.isDeleted && s.isActive).length;
          final pausedCount = stores.where((s) => !s.isDeleted && !s.isActive).length;
          final trashCount = stores.where((s) => s.isDeleted).length;

          final q = _searchQuery.toLowerCase();
          final filtered = stores.where((s) {
            final matchText = s.name.toLowerCase().contains(q) ||
                s.code.toLowerCase().contains(q) ||
                s.address.toLowerCase().contains(q) ||
                s.managerName.toLowerCase().contains(q);
            if (!matchText) return false;
            return switch (_selectedFilter) {
              'active' => !s.isDeleted && s.isActive,
              'paused' => !s.isDeleted && !s.isActive,
              'trash' => s.isDeleted,
              _ => !s.isDeleted,
            };
          }).toList();

          final isMobile = MediaQuery.sizeOf(context).width < 600;

          return ListView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quản lý Cửa hàng & Chi nhánh',
                        style: TextStyle(
                          fontSize: isMobile ? 20 : 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink1,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Xem thông tin tất cả cửa hàng; tạo, sửa, xóa hoặc khôi phục chi nhánh.',
                        style: TextStyle(fontSize: 14, color: AppColors.ink3),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _openStoreDialog(null),
                    icon: const Icon(Icons.add_business_rounded, size: 20),
                    label: const Text('Thêm Cửa hàng', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (_, constraints) {
                  final isWide = constraints.maxWidth > 700;
                  final cardW = isWide
                      ? (constraints.maxWidth - 36) / 4
                      : (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final (title, val, icon, color) in [
                        ('TỔNG CỬA HÀNG', '$totalCount', Icons.storefront_rounded, AppColors.brand600),
                        ('ĐANG HOẠT ĐỘNG', '$activeCount', Icons.check_circle_rounded, AppColors.ok),
                        ('TẠM DỪNG', '$pausedCount', Icons.pause_circle_rounded, AppColors.warn),
                        ('THÙNG RÁC (ĐÃ XÓA)', '$trashCount', Icons.delete_outline_rounded, const Color(0xFFEF4444)),
                      ])
                        AppMetricCard(
                          title: title,
                          value: val,
                          icon: icon,
                          color: color,
                          width: cardW,
                          valueFirst: true,
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              AppSearchFilterHeader(
                hintText: 'Tìm theo tên cửa hàng, mã chi nhánh, địa chỉ, quản lý...',
                onSearchChanged: (val) => setState(() => _searchQuery = val),
                filters: [
                  for (final (key, label) in [
                    ('all', 'Tất cả (${totalCount - trashCount})'),
                    ('active', 'Đang mở cửa ($activeCount)'),
                    ('paused', 'Tạm dừng ($pausedCount)'),
                    ('trash', 'Thùng rác ($trashCount)'),
                  ])
                    AppFilterChip(
                      label: label,
                      isSelected: _selectedFilter == key,
                      onTap: () => setState(() => _selectedFilter = key),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                const AppEmptyState(
                  icon: Icons.store_mall_directory_outlined,
                  title: 'Không có cửa hàng nào trong danh mục này.',
                )
              else
                LayoutBuilder(
                  builder: (_, constraints) {
                    final cardW = constraints.maxWidth < 760
                        ? constraints.maxWidth
                        : 360.0;
                    return Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        for (final store in filtered)
                          _StoreCard(
                            width: cardW,
                            store: store,
                            onEdit: () => _openStoreDialog(store),
                            onDelete: () => _openDeleteStoreDialog(store),
                            onRestore: () => _restoreStore(store),
                          ),
                      ],
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _dialogField(TextEditingController ctrl, String label, String hint) =>
      TextField(
        controller: ctrl,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
      );

  void _openStoreDialog(StoreItem? store) {
    final isEdit = store != null;
    final nameCtrl = TextEditingController(text: store?.name ?? '');
    final codeCtrl = TextEditingController(text: store?.code ?? '');
    final phoneCtrl = TextEditingController(text: store?.phone ?? '');
    final addressCtrl = TextEditingController(text: store?.address ?? '');
    final hoursCtrl = TextEditingController(text: store?.openingHours ?? '08:00 - 21:30');
    final managerCtrl = TextEditingController(text: store?.managerName ?? '');
    var isActive = store?.isActive ?? true;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (_, setDialogState) {
          final isCompact = MediaQuery.sizeOf(dialogCtx).width < 600;
          return AlertDialog(
            insetPadding: adminDialogInsetPadding(dialogCtx),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: adminDialogTitle(
              isEdit ? Icons.edit_location_alt_rounded : Icons.add_business_rounded,
              AppColors.brand600,
              isEdit ? 'Chỉnh sửa Cửa hàng' : 'Thêm Cửa hàng mới',
              iconSize: 28,
              fontSize: 18,
            ),
            content: adminDialogBody(
              maxWidth: 520,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dialogField(nameCtrl, 'Tên cửa hàng / chi nhánh *', 'VD: DHH Shop - Chi nhánh Hải Phòng'),
                  const SizedBox(height: 12),
                  adminResponsiveRow(
                    isCompact: isCompact,
                    spacing: 12,
                    children: [
                      _dialogField(codeCtrl, 'Mã chi nhánh *', 'VD: DHH-HP01'),
                      _dialogField(phoneCtrl, 'Hotline liên hệ *', 'VD: 0987654321'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _dialogField(addressCtrl, 'Địa chỉ chi nhánh *', 'Số nhà, đường, phường/xã, quận/huyện, tỉnh/thành'),
                  const SizedBox(height: 12),
                  adminResponsiveRow(
                    isCompact: isCompact,
                    spacing: 12,
                    children: [
                      _dialogField(hoursCtrl, 'Giờ mở cửa', 'VD: 08:00 - 21:30'),
                      _dialogField(managerCtrl, 'Người quản lý chi nhánh', 'Họ tên quản lý'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Trạng thái hoạt động', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text(
                      isActive ? 'Đang mở cửa nhận khách' : 'Tạm dừng hoạt động',
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: isActive,
                    activeColor: AppColors.ok,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) => setDialogState(() => isActive = val),
                  ),
                ],
              ),
            ),
            actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Hủy', style: TextStyle(color: AppColors.ink3)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                final name = nameCtrl.text;
                if (name.trim().isEmpty) {
                  AppFeedback.showSnackBar(context, 'Vui lòng nhập tên cửa hàng!', isError: true);
                  return;
                }
                final code = codeCtrl.text;
                final phone = phoneCtrl.text;
                final address = addressCtrl.text;
                final hours = hoursCtrl.text;
                final manager = managerCtrl.text;
                Navigator.pop(dialogCtx);
                await runAdminActorAction<void>(
                  ref: ref,
                  context: context,
                  successMessage: isEdit
                      ? 'Đã cập nhật thông tin cửa hàng $name.'
                      : 'Đã tạo mới cửa hàng $name.',
                  action: (uid, email) => ref.read(adminRepositoryProvider).saveStore(
                        storeId: store?.id,
                        name: name,
                        code: code,
                        phone: phone,
                        address: address,
                        openingHours: hours,
                        managerName: manager,
                        isActive: isActive,
                        adminUid: uid,
                        adminEmail: email,
                      ),
                );
              },
              child: Text(isEdit ? 'Lưu cập nhật' : 'Tạo cửa hàng'),
            ),
          ],
        );
        },
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      codeCtrl.dispose();
      phoneCtrl.dispose();
      addressCtrl.dispose();
      hoursCtrl.dispose();
      managerCtrl.dispose();
    });
  }

  void _openDeleteStoreDialog(StoreItem store) {
    final reasonCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        insetPadding: adminDialogInsetPadding(dialogCtx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          Icons.delete_sweep_rounded,
          const Color(0xFFEF4444),
          'Xoá cửa hàng',
          iconSize: 28,
          fontSize: 18,
        ),
        content: adminDialogBody(
          maxWidth: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn có chắc chắn muốn chuyển cửa hàng "${store.name}" vào thùng rác?',
                style: const TextStyle(fontSize: 14, color: AppColors.ink2),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cửa hàng sẽ tạm dừng hoạt động và có thể khôi phục lại bất kỳ lúc nào từ tab Thùng rác.',
                style: TextStyle(fontSize: 12.5, color: AppColors.ink3),
              ),
              const SizedBox(height: 16),
              _dialogField(reasonCtrl, 'Lý do xóa (ghi vào audit log)', 'VD: Hết hạn hợp đồng thuê mặt bằng...'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Hủy', style: TextStyle(color: AppColors.ink3)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              final reason = reasonCtrl.text;
              Navigator.pop(dialogCtx);
              await runAdminActorAction<void>(
                ref: ref,
                context: context,
                successMessage: 'Đã chuyển cửa hàng ${store.name} vào thùng rác.',
                successColor: const Color(0xFFEF4444),
                action: (uid, email) => ref.read(adminRepositoryProvider).deleteStore(
                      storeId: store.id,
                      storeName: store.name,
                      adminUid: uid,
                      adminEmail: email,
                      reason: reason,
                    ),
              );
            },
            child: const Text('Xác nhận xóa'),
          ),
        ],
      ),
    ).whenComplete(reasonCtrl.dispose);
  }

  Future<void> _restoreStore(StoreItem store) => runAdminActorAction<void>(
        ref: ref,
        context: context,
        errorPrefix: 'Lỗi khôi phục',
        successMessage: 'Đã khôi phục thành công cửa hàng ${store.name}.',
        action: (uid, email) => ref.read(adminRepositoryProvider).restoreStore(
              storeId: store.id,
              storeName: store.name,
              adminUid: uid,
              adminEmail: email,
            ),
      );
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({
    required this.width,
    required this.store,
    required this.onEdit,
    required this.onDelete,
    required this.onRestore,
  });

  final double width;
  final StoreItem store;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onRestore;

  Widget _infoLine(IconData icon, String text) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.ink3),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: AppColors.ink2),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final statusColor = store.isDeleted
        ? const Color(0xFFEF4444)
        : (store.isActive ? AppColors.ok : AppColors.warn);
    final statusText = store.isDeleted
        ? 'Đã xóa (Thùng rác)'
        : (store.isActive ? 'Đang hoạt động' : 'Tạm dừng');

    return Container(
      width: width,
      padding: EdgeInsets.all(width < 360 ? 16 : 20),
      decoration: adminCardDecoration(
        radius: 14,
        borderColor: store.isDeleted ? const Color(0xFFFECACA) : AppColors.line,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.storefront_rounded, color: AppColors.brand600, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: AppColors.ink1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Mã: ${store.code.isNotEmpty ? store.code : store.id}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.ink3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              adminPillBadge(
                statusText,
                fg: statusColor,
                bg: statusColor.withValues(alpha: 0.12),
                radius: 6,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _infoLine(Icons.location_on_outlined, store.address.isNotEmpty ? store.address : 'Chưa có địa chỉ'),
          const SizedBox(height: 8),
          _infoLine(Icons.phone_outlined, store.phone.isNotEmpty ? store.phone : 'Chưa có SĐT'),
          const SizedBox(height: 8),
          _infoLine(Icons.access_time_rounded, store.openingHours),
          if (store.managerName.isNotEmpty) ...[
            const SizedBox(height: 8),
            _infoLine(Icons.person_outline_rounded, 'Quản lý: ${store.managerName}'),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.bg),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (store.isDeleted)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ok,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: onRestore,
                  icon: const Icon(Icons.restore_from_trash_rounded, size: 16),
                  label: const Text('Khôi phục', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                )
              else ...[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    side: const BorderSide(color: AppColors.line2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 15, color: AppColors.ink1),
                  label: const Text('Sửa', style: TextStyle(fontSize: 12, color: AppColors.ink1, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 8),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.errLight,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.errDark),
                  tooltip: 'Xóa chi nhánh vào thùng rác',
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
