// lib/features/admin/admin_stores_screen.dart
// Màn hình Quản lý Cửa hàng & Chi nhánh theo Stitch Screen 17 UC-23.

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

  Future<void> _seedDemoStores(List<StoreItem> existing) async {
    if (existing.isNotEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Hệ thống đang có ${existing.length} chi nhánh. Chỉ khởi tạo dữ liệu mẫu khi danh sách trống.',
        backgroundColor: AppColors.navyPrimary,
      );
      return;
    }
    await runAdminActorAction<void>(
      ref: ref,
      context: context,
      errorPrefix: 'Lỗi khởi tạo mẫu',
      successMessage: 'Đã khởi tạo 3 chi nhánh Hub mẫu (Hà Nội, TP.HCM, Đà Nẵng).',
      action: (uid, email) =>
          ref.read(adminRepositoryProvider).seedInitialStoresIfEmpty(uid, email),
    );
  }

  @override
  Widget build(BuildContext context) {
    final storesAsync = ref.watch(allStoresStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: storesAsync.when(
        loading: () => const AppLoadingState(),
        error: (err, _) => AppErrorState(
          message: 'Không tải được danh sách cửa hàng: $err',
          onRetry: () => ref.invalidate(allStoresStreamProvider),
        ),
        data: (stores) {
          final totalCount = stores.length;
          final activeCount =
              stores.where((s) => !s.isDeleted && s.isActive).length;
          final pausedCount =
              stores.where((s) => !s.isDeleted && !s.isActive).length;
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

          return SingleChildScrollView(
            padding: EdgeInsets.all(isMobile ? 12 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              AdminPageHeader(
                breadcrumbs: const [
                  'HỆ THỐNG QUẢN TRỊ',
                  'PHÂN HỆ ADMIN (UC-23)',
                  'CHI NHÁNH & HUB',
                ],
                title: 'Quản lý Cửa hàng & Chi nhánh',
                badge: adminPillBadge(
                  '$activeCount Hub đang mở',
                  fg: AppColors.emerald,
                  bg: AppColors.emeraldBg,
                  borderColor: Colors.transparent,
                  icon: Icons.hub_outlined,
                ),
                subtitle:
                    'Quản trị mạng lưới showroom, kho Hub khu vực, thông tin liên hệ, giờ mở cửa và khôi phục chi nhánh từ thùng rác.',
                actions: [
                  OutlinedButton.icon(
                    onPressed: () => _seedDemoStores(stores),
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                    label: const Text(
                      'Khởi tạo Hub mẫu',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: adminOutlinedButtonStyle(
                      foregroundColor: AppColors.navyPrimary,
                      backgroundColor: AppColors.surfaceLow,
                      borderColor: AppColors.primaryFixed,
                    ),
                  ),
                  ElevatedButton.icon(
                    style: adminPrimaryButtonStyle(),
                    onPressed: () => _openStoreDialog(null),
                    icon: const Icon(Icons.add_business_rounded, size: 19),
                    label: const Text(
                      'Thêm Cửa hàng',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              SizedBox(height: isMobile ? 12 : 20),
              LayoutBuilder(
                builder: (_, constraints) {
                  final isWide = constraints.maxWidth > 760;
                  final cardW = isWide
                      ? (constraints.maxWidth - 36) / 4
                      : (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final (title, val, sub, icon, color, bg) in [
                        (
                          'TỔNG CỬA HÀNG',
                          '$totalCount',
                          'Bao gồm cả thùng rác',
                          Icons.storefront_rounded,
                          AppColors.navyPrimary,
                          AppColors.surfaceLow,
                        ),
                        (
                          'ĐANG HOẠT ĐỘNG',
                          '$activeCount',
                          'Active — mở cửa đón khách',
                          Icons.check_circle_rounded,
                          AppColors.emerald,
                          AppColors.emeraldBg,
                        ),
                        (
                          'TẠM DỪNG',
                          '$pausedCount',
                          'Inactive — bảo trì / đóng tạm',
                          Icons.pause_circle_rounded,
                          AppColors.amberWarn,
                          AppColors.amberBg,
                        ),
                        (
                          'THÙNG RÁC (ĐÃ XÓA)',
                          '$trashCount',
                          'Có thể khôi phục 1 chạm',
                          Icons.delete_outline_rounded,
                          AppColors.crimson,
                          AppColors.crimsonBg,
                        ),
                      ])
                        AppMetricCard(
                          title: title,
                          value: val,
                          subtitle: sub,
                          icon: icon,
                          color: color,
                          iconBgColor: bg,
                          width: cardW,
                          valueFirst: isMobile,
                          iconOnRight: true,
                        ),
                    ],
                  );
                },
              ),
              SizedBox(height: isMobile ? 12 : 20),
              AppSearchFilterHeader(
                hintText:
                    'Tìm theo tên cửa hàng, mã chi nhánh, địa chỉ, quản lý...',
                onSearchChanged: (val) => setState(() => _searchQuery = val),
                padding: EdgeInsets.all(isMobile ? 12 : 16),
                filters: [
                  for (final (key, label, accent) in [
                    ('all', 'Tất cả (${totalCount - trashCount})', null),
                    ('active', 'Active ($activeCount)', AppColors.emerald),
                    ('paused', 'Inactive ($pausedCount)', AppColors.amberWarn),
                    ('trash', 'Thùng rác ($trashCount)', AppColors.crimson),
                  ])
                    AppFilterChip(
                      label: label,
                      isSelected: _selectedFilter == key,
                      selectedColor: accent,
                      onTap: () => setState(() => _selectedFilter = key),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                AppEmptyState(
                  icon: Icons.store_mall_directory_outlined,
                  title: 'Không có cửa hàng nào trong danh mục này.',
                  action: stores.isEmpty
                      ? ElevatedButton.icon(
                          style: adminPrimaryButtonStyle(),
                          onPressed: () => _seedDemoStores(stores),
                          icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                          label: const Text('Khởi tạo 3 Hub mẫu ngay'),
                        )
                      : null,
                )
              else
                LayoutBuilder(
                  builder: (_, constraints) {
                    final cols = constraints.maxWidth >= 1080
                        ? 3
                        : (constraints.maxWidth >= 700 ? 2 : 1);
                    final cardW = cols == 1
                        ? constraints.maxWidth
                        : (constraints.maxWidth - (cols - 1) * 16) / cols;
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
            ),
          );
        },
      ),
    );
  }

  Widget _dialogField(
    TextEditingController ctrl,
    String label,
    String hint, {
    IconData? icon,
  }) =>
      TextField(
        controller: ctrl,
        decoration: adminInputDecoration(
          label: label,
          hint: hint,
          prefixIcon: icon != null ? Icon(icon, size: 18) : null,
          isDense: true,
        ),
      );

  void _openStoreDialog(StoreItem? store) {
    final isEdit = store != null;
    final nameCtrl = TextEditingController(text: store?.name ?? '');
    final codeCtrl = TextEditingController(text: store?.code ?? '');
    final phoneCtrl = TextEditingController(text: store?.phone ?? '');
    final addressCtrl = TextEditingController(text: store?.address ?? '');
    final hoursCtrl =
        TextEditingController(text: store?.openingHours ?? '08:00 - 21:30');
    final managerCtrl = TextEditingController(text: store?.managerName ?? '');
    var isActive = store?.isActive ?? true;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (_, setDialogState) {
          final isCompact = MediaQuery.sizeOf(dialogCtx).width < 600;
          return AlertDialog(
            backgroundColor: AppColors.card,
            surfaceTintColor: Colors.transparent,
            insetPadding: adminDialogInsetPadding(dialogCtx),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: adminDialogTitle(
              isEdit
                  ? Icons.edit_location_alt_rounded
                  : Icons.add_business_rounded,
              AppColors.navyPrimary,
              isEdit ? 'Chỉnh sửa Cửa hàng' : 'Thêm Cửa hàng mới',
              iconSize: 24,
              fontSize: 18,
            ),
            content: adminDialogBody(
              maxWidth: 520,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dialogField(
                    nameCtrl,
                    'Tên cửa hàng / chi nhánh *',
                    'VD: DHH Shop - Chi nhánh Hải Phòng',
                    icon: Icons.storefront_outlined,
                  ),
                  const SizedBox(height: 12),
                  adminResponsiveRow(
                    isCompact: isCompact,
                    spacing: 12,
                    children: [
                      _dialogField(
                        codeCtrl,
                        'Mã chi nhánh (Hub Code) *',
                        'VD: DHH-HP01',
                        icon: Icons.qr_code_outlined,
                      ),
                      _dialogField(
                        phoneCtrl,
                        'Hotline liên hệ *',
                        'VD: 0987654321',
                        icon: Icons.phone_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _dialogField(
                    addressCtrl,
                    'Địa chỉ chi nhánh *',
                    'Số nhà, đường, phường/xã, quận/huyện, tỉnh/thành',
                    icon: Icons.location_on_outlined,
                  ),
                  const SizedBox(height: 12),
                  adminResponsiveRow(
                    isCompact: isCompact,
                    spacing: 12,
                    children: [
                      _dialogField(
                        hoursCtrl,
                        'Giờ mở cửa',
                        'VD: 08:00 - 21:30',
                        icon: Icons.schedule_outlined,
                      ),
                      _dialogField(
                        managerCtrl,
                        'Người quản lý chi nhánh',
                        'Họ tên quản lý',
                        icon: Icons.person_outline_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: adminCardDecoration(
                      color: AppColors.surfaceLow,
                      radius: 10,
                      shadow: false,
                    ),
                    child: SwitchListTile(
                      title: const Text(
                        'Trạng thái hoạt động',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        isActive
                            ? 'Active — Đang mở cửa nhận khách'
                            : 'Inactive — Tạm dừng hoạt động',
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: isActive,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.navyPrimary,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) => setDialogState(() => isActive = val),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Hủy', style: TextStyle(color: AppColors.outline)),
              ),
              ElevatedButton(
                style: adminPrimaryButtonStyle(),
                onPressed: () async {
                  final name = nameCtrl.text;
                  if (name.trim().isEmpty) {
                    AppFeedback.showSnackBar(
                      context,
                      'Vui lòng nhập tên cửa hàng!',
                      isError: true,
                    );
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
                    action: (uid, email) =>
                        ref.read(adminRepositoryProvider).saveStore(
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
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(dialogCtx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          Icons.delete_sweep_rounded,
          AppColors.crimson,
          'Xoá cửa hàng',
          iconSize: 24,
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
                style: const TextStyle(fontSize: 14, color: AppColors.onSurface),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cửa hàng sẽ tạm dừng hoạt động và có thể khôi phục lại bất kỳ lúc nào từ tab Thùng rác.',
                style: TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              _dialogField(
                reasonCtrl,
                'Lý do xóa (ghi vào audit log)',
                'VD: Hết hạn hợp đồng thuê mặt bằng...',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Hủy', style: TextStyle(color: AppColors.outline)),
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(backgroundColor: AppColors.crimson),
            onPressed: () async {
              final reason = reasonCtrl.text;
              Navigator.pop(dialogCtx);
              await runAdminActorAction<void>(
                ref: ref,
                context: context,
                successMessage: 'Đã chuyển cửa hàng ${store.name} vào thùng rác.',
                successColor: AppColors.crimson,
                action: (uid, email) =>
                    ref.read(adminRepositoryProvider).deleteStore(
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
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, size: 14, color: AppColors.navyPrimary),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                  height: 1.35,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final statusColor = store.isDeleted
        ? AppColors.crimson
        : (store.isActive ? AppColors.emerald : AppColors.amberWarn);
    final statusBg = store.isDeleted
        ? AppColors.crimsonBg
        : (store.isActive ? AppColors.emeraldBg : AppColors.amberBg);
    final statusText = store.isDeleted
        ? 'Thùng rác'
        : (store.isActive ? 'Active' : 'Inactive');
    final hubCode = store.code.isNotEmpty ? store.code : store.id;

    return Container(
      width: width,
      padding: EdgeInsets.all(width < 360 ? 16 : 20),
      decoration: adminCardDecoration(
        radius: 14,
        borderColor: store.isDeleted ? AppColors.crimsonBg : AppColors.line,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryFixed),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: AppColors.navyPrimary,
                  size: 22,
                ),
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
                        fontSize: 15,
                        color: AppColors.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryFixed,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            hubCode,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'monospace',
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ),
                        adminPillBadge(
                          statusText,
                          fg: statusColor,
                          bg: statusBg,
                          borderColor: Colors.transparent,
                          fontSize: 11,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _infoLine(
            Icons.location_on_outlined,
            store.address.isNotEmpty ? store.address : 'Chưa có địa chỉ',
          ),
          const SizedBox(height: 8),
          _infoLine(
            Icons.phone_outlined,
            store.phone.isNotEmpty ? store.phone : 'Chưa có SĐT',
          ),
          const SizedBox(height: 8),
          _infoLine(Icons.access_time_rounded, store.openingHours),
          if (store.managerName.isNotEmpty) ...[
            const SizedBox(height: 8),
            _infoLine(
              Icons.person_outline_rounded,
              'Quản lý: ${store.managerName}',
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.surfaceContainer),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (store.isDeleted)
                ElevatedButton.icon(
                  style: adminPrimaryButtonStyle(
                    backgroundColor: AppColors.emerald,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  onPressed: onRestore,
                  icon: const Icon(Icons.restore_from_trash_rounded, size: 16),
                  label: const Text(
                    'Khôi phục',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                )
              else ...[
                OutlinedButton.icon(
                  style: adminOutlinedButtonStyle(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onPressed: onEdit,
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 15,
                    color: AppColors.navyPrimary,
                  ),
                  label: const Text(
                    'Sửa',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.crimsonBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 17,
                    color: AppColors.crimson,
                  ),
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
