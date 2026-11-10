// lib/features/admin/admin_stores_screen.dart
// Màn hình Quản lý Cửa hàng theo đặc tả §6.1:
// - Quyền 2: Xem thông tin tất cả cửa hàng
// - Quyền 3: Tạo/sửa/xóa/khôi phục cửa hàng (khi mở rộng)
// Mọi hành động đều ghi nhận vào audit_logs.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/store_item.dart';
import '../../repositories/admin_repository.dart';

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
  String _selectedFilter = 'all'; // all, active, inactive, trash

  @override
  Widget build(BuildContext context) {
    final storesAsync = ref.watch(allStoresStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: storesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.errDark, size: 48),
              const SizedBox(height: 12),
              Text('Không tải được danh sách cửa hàng: $err',
                  style: const TextStyle(color: AppColors.ink1, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(allStoresStreamProvider),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
        data: (stores) {
          final totalCount = stores.length;
          final activeCount = stores.where((s) => !s.isDeleted && s.isActive).length;
          final pausedCount = stores.where((s) => !s.isDeleted && !s.isActive).length;
          final trashCount = stores.where((s) => s.isDeleted).length;

          // Lọc danh sách
          final filtered = stores.where((s) {
            final q = _searchQuery.toLowerCase();
            final matchText = s.name.toLowerCase().contains(q) ||
                s.code.toLowerCase().contains(q) ||
                s.address.toLowerCase().contains(q) ||
                s.managerName.toLowerCase().contains(q);
            if (!matchText) return false;

            if (_selectedFilter == 'active') return !s.isDeleted && s.isActive;
            if (_selectedFilter == 'paused') return !s.isDeleted && !s.isActive;
            if (_selectedFilter == 'trash') return s.isDeleted;
            return !s.isDeleted; // default 'all' shows all non-deleted
          }).toList();

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // Header & Add Store Button
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Quản lý Cửa hàng & Chi nhánh',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Xem thông tin tất cả cửa hàng; tạo, sửa, xóa hoặc khôi phục chi nhánh.',
                          style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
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

              // Overview Metric Cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 700;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _MetricCard(
                        title: 'TỔNG CỬA HÀNG',
                        value: '$totalCount',
                        icon: Icons.storefront_rounded,
                        color: const Color(0xFF0284C7),
                        width: isWide ? (constraints.maxWidth - 36) / 4 : (constraints.maxWidth - 12) / 2,
                      ),
                      _MetricCard(
                        title: 'ĐANG HOẠT ĐỘNG',
                        value: '$activeCount',
                        icon: Icons.check_circle_rounded,
                        color: const Color(0xFF10B981),
                        width: isWide ? (constraints.maxWidth - 36) / 4 : (constraints.maxWidth - 12) / 2,
                      ),
                      _MetricCard(
                        title: 'TẠM DỪNG',
                        value: '$pausedCount',
                        icon: Icons.pause_circle_rounded,
                        color: const Color(0xFFF59E0B),
                        width: isWide ? (constraints.maxWidth - 36) / 4 : (constraints.maxWidth - 12) / 2,
                      ),
                      _MetricCard(
                        title: 'THÙNG RÁC (ĐÃ XÓA)',
                        value: '$trashCount',
                        icon: Icons.delete_outline_rounded,
                        color: const Color(0xFFEF4444),
                        width: isWide ? (constraints.maxWidth - 36) / 4 : (constraints.maxWidth - 12) / 2,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),

              // Search & Filter
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Tìm theo tên cửa hàng, mã chi nhánh, địa chỉ, quản lý...',
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B)),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'Tất cả (${totalCount - trashCount})',
                            isSelected: _selectedFilter == 'all',
                            onTap: () => setState(() => _selectedFilter = 'all'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Đang mở cửa ($activeCount)',
                            isSelected: _selectedFilter == 'active',
                            onTap: () => setState(() => _selectedFilter = 'active'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Tạm dừng ($pausedCount)',
                            isSelected: _selectedFilter == 'paused',
                            onTap: () => setState(() => _selectedFilter = 'paused'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Thùng rác ($trashCount)',
                            isSelected: _selectedFilter == 'trash',
                            onTap: () => setState(() => _selectedFilter = 'trash'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Store Cards Grid
              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Center(
                    child: Text('Không có cửa hàng nào trong danh mục này.',
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 15)),
                  ),
                )
              else
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    for (final store in filtered)
                      _StoreCard(
                        store: store,
                        onEdit: () => _openStoreDialog(store),
                        onDelete: () => _openDeleteStoreDialog(store),
                        onRestore: () => _restoreStore(store),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  void _openStoreDialog(StoreItem? store) {
    final isEdit = store != null;
    final nameCtrl = TextEditingController(text: store?.name ?? '');
    final codeCtrl = TextEditingController(text: store?.code ?? '');
    final phoneCtrl = TextEditingController(text: store?.phone ?? '');
    final addressCtrl = TextEditingController(text: store?.address ?? '');
    final hoursCtrl = TextEditingController(text: store?.openingHours ?? '08:00 - 21:30');
    final managerCtrl = TextEditingController(text: store?.managerName ?? '');
    bool isActive = store?.isActive ?? true;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Icon(isEdit ? Icons.edit_location_alt_rounded : Icons.add_business_rounded,
                      color: const Color(0xFF0284C7), size: 28),
                  const SizedBox(width: 10),
                  Text(isEdit ? 'Chỉnh sửa Cửa hàng' : 'Thêm Cửa hàng mới',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                ],
              ),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Tên cửa hàng / chi nhánh *',
                          hintText: 'VD: DHH Shop - Chi nhánh Hải Phòng',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: codeCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Mã chi nhánh *',
                                hintText: 'VD: DHH-HP01',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: phoneCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Hotline liên hệ *',
                                hintText: 'VD: 0987654321',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Địa chỉ chi nhánh *',
                          hintText: 'Số nhà, đường, phường/xã, quận/huyện, tỉnh/thành',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: hoursCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Giờ mở cửa',
                                hintText: 'VD: 08:00 - 21:30',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: managerCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Người quản lý chi nhánh',
                                hintText: 'Họ tên quản lý',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        title: const Text('Trạng thái hoạt động', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(isActive ? 'Đang mở cửa nhận khách' : 'Tạm dừng hoạt động', style: const TextStyle(fontSize: 12)),
                        value: isActive,
                        activeColor: const Color(0xFF10B981),
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) => setDialogState(() => isActive = val),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text('Hủy', style: TextStyle(color: Color(0xFF64748B))),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Vui lòng nhập tên cửa hàng!'), backgroundColor: Colors.red),
                      );
                      return;
                    }
                    final currentAdmin = FirebaseAuth.instance.currentUser;
                    final adminUid = currentAdmin?.uid ?? 'admin';
                    final adminEmail = currentAdmin?.email ?? 'admin@demo.com';

                    Navigator.pop(dialogCtx);
                    try {
                      await ref.read(adminRepositoryProvider).saveStore(
                            storeId: store?.id,
                            name: nameCtrl.text,
                            code: codeCtrl.text,
                            phone: phoneCtrl.text,
                            address: addressCtrl.text,
                            openingHours: hoursCtrl.text,
                            managerName: managerCtrl.text,
                            isActive: isActive,
                            adminUid: adminUid,
                            adminEmail: adminEmail,
                          );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isEdit
                                ? 'Đã cập nhật thông tin cửa hàng ${nameCtrl.text}.'
                                : 'Đã tạo mới cửa hàng ${nameCtrl.text}.'),
                            backgroundColor: const Color(0xFF10B981),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
                        );
                      }
                    }
                  },
                  child: Text(isEdit ? 'Lưu cập nhật' : 'Tạo cửa hàng'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openDeleteStoreDialog(StoreItem store) {
    final reasonCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.delete_sweep_rounded, color: Color(0xFFEF4444), size: 28),
              SizedBox(width: 10),
              Text('Xoá cửa hàng', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bạn có chắc chắn muốn chuyển cửa hàng "${store.name}" vào thùng rác?',
                  style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Cửa hàng sẽ tạm dừng hoạt động và có thể khôi phục lại bất kỳ lúc nào từ tab Thùng rác.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lý do xóa (ghi vào audit log)',
                    hintText: 'VD: Hết hạn hợp đồng thuê mặt bằng...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Hủy', style: TextStyle(color: Color(0xFF64748B))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                final currentAdmin = FirebaseAuth.instance.currentUser;
                final adminUid = currentAdmin?.uid ?? 'admin';
                final adminEmail = currentAdmin?.email ?? 'admin@demo.com';

                Navigator.pop(dialogCtx);
                try {
                  await ref.read(adminRepositoryProvider).deleteStore(
                        storeId: store.id,
                        storeName: store.name,
                        adminUid: adminUid,
                        adminEmail: adminEmail,
                        reason: reasonCtrl.text,
                      );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Đã chuyển cửa hàng ${store.name} vào thùng rác.'),
                        backgroundColor: const Color(0xFFEF4444),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
              child: const Text('Xác nhận xóa'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _restoreStore(StoreItem store) async {
    final currentAdmin = FirebaseAuth.instance.currentUser;
    final adminUid = currentAdmin?.uid ?? 'admin';
    final adminEmail = currentAdmin?.email ?? 'admin@demo.com';

    try {
      await ref.read(adminRepositoryProvider).restoreStore(
            storeId: store.id,
            storeName: store.name,
            adminUid: adminUid,
            adminEmail: adminEmail,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã khôi phục thành công cửa hàng ${store.name}.'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khôi phục: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.width,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: color,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({
    required this.store,
    required this.onEdit,
    required this.onDelete,
    required this.onRestore,
  });

  final StoreItem store;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final statusColor = store.isDeleted
        ? const Color(0xFFEF4444)
        : (store.isActive ? const Color(0xFF10B981) : const Color(0xFFF59E0B));
    final statusText = store.isDeleted
        ? 'Đã xóa (Thùng rác)'
        : (store.isActive ? 'Đang hoạt động' : 'Tạm dừng');

    return Container(
      width: 360,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: store.isDeleted ? const Color(0xFFFECACA) : const Color(0xFFE2E8F0),
        ),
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
                child: const Icon(Icons.storefront_rounded, color: Color(0xFF0284C7), size: 24),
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
                        color: Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Mã: ${store.code.isNotEmpty ? store.code : store.id}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoLine(icon: Icons.location_on_outlined, text: store.address.isNotEmpty ? store.address : 'Chưa có địa chỉ'),
          const SizedBox(height: 8),
          _InfoLine(icon: Icons.phone_outlined, text: store.phone.isNotEmpty ? store.phone : 'Chưa có SĐT'),
          const SizedBox(height: 8),
          _InfoLine(icon: Icons.access_time_rounded, text: store.openingHours),
          if (store.managerName.isNotEmpty) ...[
            const SizedBox(height: 8),
            _InfoLine(icon: Icons.person_outline_rounded, text: 'Quản lý: ${store.managerName}'),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),

          // Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (store.isDeleted)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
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
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 15, color: Color(0xFF0F172A)),
                  label: const Text('Sửa', style: TextStyle(fontSize: 12, color: Color(0xFF0F172A), fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 8),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFFEE2E2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 17, color: Color(0xFFDC2626)),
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

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF64748B)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
