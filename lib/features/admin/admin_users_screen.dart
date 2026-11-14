// lib/features/admin/admin_users_screen.dart
// Màn hình Quản lý Người dùng, Phân quyền & Hồ sơ Khách hàng 360° theo đặc tả §6.1.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/csv_exporter.dart';
import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../../models/user_profile.dart';
import '../../repositories/admin_repository.dart';
import '../seller/seller_providers.dart';
import 'widgets/admin_ui_helpers.dart';
import 'widgets/customer_360_dialog.dart';

final allUsersStreamProvider = StreamProvider<List<UserProfile>>((ref) {
  return ref.watch(adminRepositoryProvider).allUsersStream();
});

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _searchQuery = '';
  String _selectedRoleFilter = 'all';
  String _selectedTierFilter = 'all';
  String _sortMode = 'default';

  Future<void> _exportUsersCsv(
    List<UserProfile> users,
    Map<String, AdminUserOrderStats> statsMap,
  ) async {
    const headers = [
      'UID',
      'Họ tên',
      'Email',
      'Số điện thoại',
      'Vai trò',
      'Trạng thái tài khoản',
      'Hạng thành viên',
      'Tổng đơn hàng',
      'Đơn hoàn thành',
      'Đơn đã huỷ',
      'Tổng chi tiêu hợp lệ (VNĐ)',
    ];
    final rows = users.map((u) {
      final st = statsMap[u.uid] ?? const AdminUserOrderStats();
      return [
        u.uid,
        u.displayName,
        u.email,
        u.phone,
        u.isRootAdmin ? 'SUPER ADMIN' : u.role.name.toUpperCase(),
        u.isActive ? 'Hoạt động' : 'Đã khoá',
        u.role == UserRole.customer ? st.effectiveTierFor(u).label : 'Nội bộ',
        st.totalOrders.toString(),
        st.completedOrders.toString(),
        st.canceledOrders.toString(),
        st.validSpent.round().toString(),
      ];
    }).toList();

    final downloaded = await CsvExporter.exportCsv(
      filename: 'dhhshop_nguoi_dung_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );
    if (!mounted) return;
    AppFeedback.showSnackBar(
      context,
      downloaded
          ? 'Đã xuất file CSV ${users.length} người dùng.'
          : 'Đã sao chép bảng CSV người dùng vào bộ nhớ tạm.',
      backgroundColor: const Color(0xFF10B981),
    );
  }

  List<UserProfile> _filterAndSort(
    List<UserProfile> users,
    Map<String, AdminUserOrderStats> statsMap,
  ) {
    final sorted = [...users]..sort((a, b) {
        final stA = statsMap[a.uid];
        final stB = statsMap[b.uid];
        if (_sortMode == 'spent_desc') {
          final cmp = (stB?.validSpent ?? 0).compareTo(stA?.validSpent ?? 0);
          if (cmp != 0) return cmp;
        } else if (_sortMode == 'orders_desc') {
          final cmp = (stB?.totalOrders ?? 0).compareTo(stA?.totalOrders ?? 0);
          if (cmp != 0) return cmp;
        }
        if (a.isRootAdmin != b.isRootAdmin) return a.isRootAdmin ? -1 : 1;
        return a.email.compareTo(b.email);
      });

    final q = _searchQuery.toLowerCase();
    final normQ = normalizeSearch(_searchQuery);
    return sorted.where((u) {
      final matchText = u.email.toLowerCase().contains(q) ||
          u.displayName.toLowerCase().contains(q) ||
          (normQ.isNotEmpty && normalizeSearch(u.displayName).contains(normQ)) ||
          u.phone.toLowerCase().contains(q) ||
          u.uid.toLowerCase().contains(q);
      if (!matchText) return false;
      final st = statsMap[u.uid] ?? const AdminUserOrderStats();
      final effTier = st.effectiveTierFor(u);
      switch (_selectedRoleFilter) {
        case 'customer':
          if (u.role != UserRole.customer) return false;
        case 'seller':
          if (u.role != UserRole.seller) return false;
        case 'admin':
          if (u.role != UserRole.admin) return false;
        case 'locked':
          if (u.isActive) return false;
        case 'loyal':
          final isLoyal = effTier == CustomerTier.silver ||
              effTier == CustomerTier.gold ||
              effTier == CustomerTier.vip;
          if (u.role != UserRole.customer || !isLoyal) return false;
      }
      if (_selectedTierFilter != 'all' && effTier.name != _selectedTierFilter) {
        return false;
      }
      return true;
    }).toList();
  }

  void _openChangeRoleDialog(
    UserProfile user, {
    required bool isCallerRootAdmin,
  }) {
    UserRole selectedRole = user.role;
    final reasonCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          insetPadding: adminDialogInsetPadding(dialogCtx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: adminDialogTitle(
            Icons.manage_accounts_rounded,
            const Color(0xFF4F46E5),
            'Phân quyền tài khoản',
            iconSize: 28,
            fontSize: 18,
          ),
          content: adminDialogBody(
            maxWidth: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tài khoản: ${user.email}',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink1)),
                const SizedBox(height: 16),
                const Text('Chọn vai trò mới:',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF475569))),
                const SizedBox(height: 8),
                for (final (role, title, desc, enabled) in [
                  (
                    UserRole.customer,
                    'Customer (Khách hàng)',
                    'Mua hàng, quản lý đơn cá nhân, chat tư vấn AI.',
                    true,
                  ),
                  (
                    UserRole.seller,
                    'Seller (Nhân viên bán hàng)',
                    'Quản lý đơn, sản phẩm, điều chỉnh kho, xác nhận thanh toán.',
                    true,
                  ),
                  (
                    UserRole.admin,
                    isCallerRootAdmin
                        ? 'Admin (Quản trị viên toàn hệ thống)'
                        : 'Admin (Chỉ Super Admin gốc được bổ nhiệm)',
                    isCallerRootAdmin
                        ? 'Toàn quyền: phân quyền, cửa hàng, break-glass, audit log.'
                        : 'Bạn đang là Admin được cấp quyền nên chỉ được phân quyền Customer ↔ Seller.',
                    isCallerRootAdmin,
                  ),
                ]) ...[
                  _RoleOption(
                    role: role,
                    title: title,
                    desc: desc,
                    isSelected: selectedRole == role,
                    onTap: enabled
                        ? () => setDialogState(() => selectedRole = role)
                        : () {},
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: reasonCtrl,
                  decoration: InputDecoration(
                    labelText: 'Lý do phân quyền (ghi vào audit log)',
                    hintText: 'VD: Nâng quyền nhân viên kinh doanh mới...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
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
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                Navigator.pop(dialogCtx);
                if (selectedRole == user.role) return;
                await runAdminActorAction<void>(
                  ref: ref,
                  context: context,
                  errorPrefix: 'Lỗi khi đổi quyền',
                  successMessage:
                      'Đã cập nhật vai trò cho ${user.email} thành ${selectedRole.name.toUpperCase()}.',
                  successColor: const Color(0xFF10B981),
                  action: (uid, email) =>
                      ref.read(adminRepositoryProvider).changeUserRole(
                            targetUid: user.uid,
                            targetEmail: user.email,
                            oldRole: user.role,
                            newRole: selectedRole,
                            reason: reasonCtrl.text,
                            adminUid: uid,
                            adminEmail: email,
                          ),
                );
              },
              child: const Text('Xác nhận đổi quyền'),
            ),
          ],
        ),
      ),
    ).whenComplete(reasonCtrl.dispose);
  }

  void _openToggleActiveDialog(UserProfile user) {
    final nextActive = !user.isActive;
    final reasonCtrl = TextEditingController();
    final accent = nextActive ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        insetPadding: adminDialogInsetPadding(dialogCtx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          nextActive ? Icons.lock_open_rounded : Icons.lock_rounded,
          accent,
          nextActive ? 'Mở khóa tài khoản' : 'Khóa tài khoản',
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
                nextActive
                    ? 'Bạn có chắc chắn muốn mở khóa cho tài khoản ${user.email}?'
                    : 'Khi bị khóa, người dùng ${user.email} sẽ không thể đăng nhập hoặc thực hiện bất kỳ giao dịch nào trên hệ thống.',
                style: const TextStyle(fontSize: 14, color: AppColors.ink2),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonCtrl,
                decoration: InputDecoration(
                  labelText: 'Lý do thao tác (ghi vào audit log)',
                  hintText: nextActive
                      ? 'VD: Khách đã xác minh danh tính...'
                      : 'VD: Nghi vấn gian lận đơn hàng...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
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
              backgroundColor: accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              await runAdminActorAction<void>(
                ref: ref,
                context: context,
                successMessage: nextActive
                    ? 'Đã mở khóa tài khoản ${user.email}.'
                    : 'Đã khóa tài khoản ${user.email}.',
                successColor: accent,
                action: (uid, email) =>
                    ref.read(adminRepositoryProvider).toggleUserActive(
                          targetUid: user.uid,
                          targetEmail: user.email,
                          currentActive: user.isActive,
                          reason: reasonCtrl.text,
                          adminUid: uid,
                          adminEmail: email,
                        ),
              );
            },
            child: Text(nextActive ? 'Mở khóa ngay' : 'Khóa tài khoản'),
          ),
        ],
      ),
    ).whenComplete(reasonCtrl.dispose);
  }

  void _openCustomer360Dialog(UserProfile user, AdminUserOrderStats stats) {
    showDialog<void>(
      context: context,
      builder: (_) => AdminCustomer360Dialog(user: user, stats: stats),
    );
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(allUsersStreamProvider);
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);
    final statsMap =
        AdminUserOrderStats.buildMap(ordersAsync.value ?? const <Order>[]);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: usersAsync.when(
        loading: () => const AppLoadingState(),
        error: (err, _) => AppErrorState(
          message: 'Không tải được danh sách người dùng: $err',
          onRetry: () => ref.invalidate(allUsersStreamProvider),
        ),
        data: (users) {
          final currentAdminUid = ref.watch(authStateProvider).value?.uid ?? '';
          final callerProfile = currentAdminUid.isNotEmpty
              ? users.where((u) => u.uid == currentAdminUid).firstOrNull
              : users.where((u) => u.isRootAdmin).firstOrNull;
          final isCallerRootAdmin = callerProfile?.isRootAdmin ?? false;

          final customerCount = users.where((u) => u.role == UserRole.customer).length;
          final sellerCount = users.where((u) => u.role == UserRole.seller).length;
          final adminCount = users.where((u) => u.role == UserRole.admin).length;
          final lockedCount = users.where((u) => !u.isActive).length;
          final loyalCount = users.where((u) {
            if (u.role != UserRole.customer) return false;
            final st = statsMap[u.uid];
            return st != null && st.validSpent >= 5000000;
          }).length;

          final filtered = _filterAndSort(users, statsMap);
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
                        'Quản lý Người dùng & Hồ sơ 360°',
                        style: TextStyle(
                          fontSize: isMobile ? 20 : 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink1,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Xem chi tiêu, hạng thành viên, lịch sử đơn hàng & sổ địa chỉ; khóa/mở khóa và phân quyền tài khoản.',
                        style: TextStyle(fontSize: 13.5, color: AppColors.ink3),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: filtered.isEmpty
                        ? null
                        : () => _exportUsersCsv(filtered, statsMap),
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text('Xuất CSV Người dùng',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.ink1,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (_, constraints) {
                  final isWide = constraints.maxWidth > 700;
                  final w5 = isWide
                      ? (constraints.maxWidth - 48) / 5
                      : (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final (title, val, icon, color, w) in [
                        ('TỔNG NGƯỜI DÙNG', '${users.length}', Icons.people_alt_rounded, const Color(0xFF3B82F6), w5),
                        ('KHÁCH HÀNG', '$customerCount', Icons.person_rounded, const Color(0xFF10B981), w5),
                        ('NHÂN VIÊN (SELLER)', '$sellerCount', Icons.store_rounded, AppColors.warn, w5),
                        ('QUẢN TRỊ (ADMIN)', '$adminCount', Icons.shield_rounded, const Color(0xFF8B5CF6), w5),
                        ('ĐANG BỊ KHÓA', '$lockedCount', Icons.lock_person_rounded, const Color(0xFFEF4444), isWide ? w5 : constraints.maxWidth),
                      ])
                        AppMetricCard(
                          title: title,
                          value: val,
                          icon: icon,
                          color: color,
                          width: w,
                          valueFirst: true,
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: adminCardDecoration(radius: 12),
                child: Column(
                  children: [
                    TextField(
                      decoration: adminInputDecoration(
                        hint: 'Tìm theo email, họ tên, số điện thoại hoặc UID...',
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.ink3),
                        fillColor: const Color(0xFFF8FAFC),
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (key, label) in [
                              ('all', 'Tất cả (${users.length})'),
                              ('customer', 'Khách hàng ($customerCount)'),
                              ('loyal', 'Thân thiết / VIP ($loyalCount)'),
                              ('seller', 'Nhân viên ($sellerCount)'),
                              ('admin', 'Quản trị viên ($adminCount)'),
                              ('locked', 'Đang khóa ($lockedCount)'),
                            ])
                              AppFilterChip(
                                label: label,
                                isSelected: _selectedRoleFilter == key,
                                onTap: () => setState(() => _selectedRoleFilter = key),
                              ),
                          ],
                        ),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            DropdownButton<String>(
                              value: _selectedTierFilter,
                              underline: const SizedBox(),
                              items: const [
                                DropdownMenuItem(
                                  value: 'all',
                                  child: Text('Hạng: Tất cả', style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'vip',
                                  child: Text('💎 VIP Kim Cương', style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'gold',
                                  child: Text('👑 Hạng Vàng', style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'silver',
                                  child: Text('🥈 Hạng Bạc', style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'member',
                                  child: Text('Thành viên', style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'newbie',
                                  child: Text('Khách mới', style: TextStyle(fontSize: 12.5)),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _selectedTierFilter = v);
                              },
                            ),
                            DropdownButton<String>(
                              value: _sortMode,
                              underline: const SizedBox(),
                              items: const [
                                DropdownMenuItem(
                                  value: 'default',
                                  child: Text('Sắp xếp: Mặc định', style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'spent_desc',
                                  child: Text('Chi tiêu cao nhất', style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'orders_desc',
                                  child: Text('Nhiều đơn hàng nhất', style: TextStyle(fontSize: 12.5)),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _sortMode = v);
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: adminCardDecoration(radius: 12),
                child: filtered.isEmpty
                    ? const AppEmptyState(
                        icon: Icons.people_outline,
                        title: 'Không tìm thấy người dùng phù hợp.',
                      )
                    : LayoutBuilder(
                        builder: (_, constraints) {
                          final isCompact = constraints.maxWidth < 860;
                          return Column(
                            children: [
                              if (!isCompact)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 14),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(12)),
                                    border: Border(
                                        bottom: BorderSide(color: AppColors.line)),
                                  ),
                                  child: const Row(
                                    children: [
                                      Expanded(flex: 3, child: Text('NGƯỜI DÙNG / EMAIL', style: _colStyle)),
                                      Expanded(flex: 2, child: Text('ĐIỆN THOẠI', style: _colStyle)),
                                      Expanded(flex: 2, child: Text('VAI TRÒ (ROLE)', style: _colStyle)),
                                      Expanded(flex: 2, child: Text('ĐƠN & CHI TIÊU', style: _colStyle)),
                                      Expanded(flex: 2, child: Text('TRẠNG THÁI', style: _colStyle)),
                                      SizedBox(width: 215, child: Text('THAO TÁC', style: _colStyle)),
                                    ],
                                  ),
                                ),
                              for (int i = 0; i < filtered.length; i++)
                                _UserTableRow(
                                  user: filtered[i],
                                  stats: statsMap[filtered[i].uid] ??
                                      const AdminUserOrderStats(),
                                  isLast: i == filtered.length - 1,
                                  isCompact: isCompact,
                                  currentAdminUid: currentAdminUid,
                                  isCallerRootAdmin: isCallerRootAdmin,
                                  onOpen360: () => _openCustomer360Dialog(
                                    filtered[i],
                                    statsMap[filtered[i].uid] ??
                                        const AdminUserOrderStats(),
                                  ),
                                  onChangeRole: () => _openChangeRoleDialog(
                                    filtered[i],
                                    isCallerRootAdmin: isCallerRootAdmin,
                                  ),
                                  onToggleActive: () =>
                                      _openToggleActiveDialog(filtered[i]),
                                ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  static const _colStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.bold,
    color: AppColors.ink3,
    letterSpacing: 0.5,
  );
}

class _UserTableRow extends StatelessWidget {
  const _UserTableRow({
    required this.user,
    required this.stats,
    required this.isLast,
    required this.isCompact,
    required this.currentAdminUid,
    required this.isCallerRootAdmin,
    required this.onOpen360,
    required this.onChangeRole,
    required this.onToggleActive,
  });

  final UserProfile user;
  final AdminUserOrderStats stats;
  final bool isLast;
  final bool isCompact;
  final String currentAdminUid;
  final bool isCallerRootAdmin;
  final VoidCallback onOpen360;
  final VoidCallback onChangeRole;
  final VoidCallback onToggleActive;

  @override
  Widget build(BuildContext context) {
    final isSelf = user.uid == currentAdminUid;
    final isRootTarget = user.isRootAdmin;
    final isPeerAdminBlocked = !isRootTarget &&
        !isSelf &&
        user.role == UserRole.admin &&
        !isCallerRootAdmin;

    final roleColor = isRootTarget
        ? const Color(0xFFD97706)
        : switch (user.role) {
            UserRole.admin => const Color(0xFF8B5CF6),
            UserRole.seller => const Color(0xFF059669),
            UserRole.customer => const Color(0xFF2563EB),
          };
    final roleBg = roleColor.withValues(alpha: 0.12);
    final roleText = isRootTarget
        ? '👑 SUPER ADMIN (Gốc)'
        : switch (user.role) {
            UserRole.admin => 'ADMIN (Quản trị)',
            UserRole.seller => 'SELLER (Nhân viên)',
            UserRole.customer => 'CUSTOMER (Khách)',
          };

    final avatar = CircleAvatar(
      radius: isCompact ? 17 : 18,
      backgroundColor: roleBg,
      child: Text(
        user.displayName.isNotEmpty
            ? user.displayName[0].toUpperCase()
            : (user.email.isNotEmpty ? user.email[0].toUpperCase() : 'U'),
        style: TextStyle(fontWeight: FontWeight.bold, color: roleColor, fontSize: 14),
      ),
    );

    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                user.displayName.isNotEmpty
                    ? user.displayName
                    : user.email.split('@').first,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.ink1,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isSelf) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0E7FF),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Bạn',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4338CA),
                  ),
                ),
              ),
            ],
          ],
        ),
        Text(
          user.email,
          style: const TextStyle(fontSize: 12, color: AppColors.ink3),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final roleBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: roleBg, borderRadius: BorderRadius.circular(6)),
      child: Text(
        roleText,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: roleColor),
      ),
    );

    final statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: user.isActive ? const Color(0xFFECFDF5) : AppColors.errLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: user.isActive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            user.isActive ? 'Hoạt động' : 'Đã khóa',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: user.isActive ? const Color(0xFF047857) : AppColors.errDark,
            ),
          ),
        ],
      ),
    );

    final isInternalZeroOrder = user.role != UserRole.customer &&
        stats.totalOrders == 0 &&
        user.tierOverride == null;
    final effTier = stats.effectiveTierFor(user);
    final badgeLabel = isInternalZeroOrder
        ? 'Nội bộ hệ thống'
        : (user.tierOverride != null ? '★ ${effTier.label}' : effTier.label);
    final badgeBg = isInternalZeroOrder ? AppColors.bg : effTier.bgColor;
    final badgeColor = isInternalZeroOrder ? const Color(0xFF475569) : effTier.color;

    List<Widget> buildProtectedOrActionButtons() {
      if (isRootTarget) {
        return [
          _guardBadge(
            tooltip: isCompact
                ? null
                : 'Tài khoản Super Admin gốc (Root) bất khả xâm phạm — không ai được phép khóa hoặc hạ quyền.',
            bg: AppColors.warnLight,
            border: const Color(0xFFFDE68A),
            fg: const Color(0xFFB45309),
            icon: Icons.verified_user_rounded,
            label: 'Bảo vệ gốc',
          ),
        ];
      }
      if (isSelf) {
        return [
          _guardBadge(
            tooltip: isCompact
                ? null
                : 'Không thể tự khóa hoặc tự hạ quyền của chính tài khoản đang đăng nhập.',
            bg: AppColors.bg,
            border: AppColors.line,
            fg: AppColors.ink3,
            label: 'Đang đăng nhập',
          ),
        ];
      }
      if (isPeerAdminBlocked) {
        return [
          _guardBadge(
            tooltip: isCompact
                ? null
                : 'Chỉ Super Admin gốc (admin@demo.com) mới có quyền khóa hoặc thay đổi vai trò của Quản trị viên khác.',
            bg: const Color(0xFFF3E8FF),
            border: const Color(0xFFD8B4FE),
            fg: const Color(0xFF6B21A8),
            icon: Icons.shield_outlined,
            label: 'Đồng cấp Admin',
          ),
        ];
      }
      return [
        Tooltip(
          message: isCompact ? '' : 'Phân quyền tài khoản',
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              side: const BorderSide(color: AppColors.line2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: onChangeRole,
            icon: const Icon(Icons.manage_accounts_rounded,
                size: 16, color: Color(0xFF4338CA)),
            label: const Text('Quyền',
                style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF4338CA),
                    fontWeight: FontWeight.w600)),
          ),
        ),
        if (!isCompact) const SizedBox(width: 6),
        Tooltip(
          message: isCompact
              ? ''
              : (user.isActive ? 'Khóa tài khoản' : 'Mở khóa tài khoản'),
          child: IconButton(
            constraints: isCompact
                ? const BoxConstraints(minWidth: 36, minHeight: 36)
                : null,
            padding: isCompact ? const EdgeInsets.all(6) : null,
            style: IconButton.styleFrom(
              backgroundColor:
                  user.isActive ? AppColors.errLight : AppColors.okLight,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: onToggleActive,
            icon: Icon(
              user.isActive ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
              size: 17,
              color: user.isActive ? AppColors.err : AppColors.ok,
            ),
          ),
        ),
      ];
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 14 : 20,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: user.isActive ? Colors.transparent : const Color(0xFFFEF2F2),
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: isCompact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    avatar,
                    const SizedBox(width: 10),
                    Expanded(child: identity),
                    const SizedBox(width: 8),
                    statusBadge,
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    roleBadge,
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.phone_outlined,
                            size: 13.5, color: AppColors.ink4),
                        const SizedBox(width: 4),
                        Text(
                          user.phone.isNotEmpty ? user.phone : 'Chưa cập nhật',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: user.phone.isNotEmpty
                                ? AppColors.ink2
                                : AppColors.ink4,
                          ),
                        ),
                      ],
                    ),
                    if (user.role == UserRole.customer || stats.totalOrders > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '$badgeLabel • ${stats.totalOrders} đơn (${formatPrice(stats.validSpent)})',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: badgeColor,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 7),
                        side: const BorderSide(color: AppColors.brand200),
                        backgroundColor: AppColors.brand50,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6)),
                      ),
                      onPressed: onOpen360,
                      icon: const Icon(Icons.insights_rounded,
                          size: 15, color: AppColors.brand600),
                      label: const Text('Hồ sơ',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.brand600,
                              fontWeight: FontWeight.w700)),
                    ),
                    ...buildProtectedOrActionButtons(),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      avatar,
                      const SizedBox(width: 12),
                      Expanded(child: identity),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    user.phone.isNotEmpty ? user.phone : 'Chưa cập nhật',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: user.phone.isNotEmpty ? AppColors.ink2 : AppColors.ink4,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Align(alignment: Alignment.centerLeft, child: roleBadge),
                ),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: onOpen360,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              badgeLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: badgeColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${stats.totalOrders} đơn • ${formatPrice(stats.validSpent)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink2,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Align(alignment: Alignment.centerLeft, child: statusBadge),
                ),
                SizedBox(
                  width: 215,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Tooltip(
                        message:
                            'Xem hồ sơ Khách hàng 360° (lịch sử đơn, chi tiêu, sổ địa chỉ)',
                        child: IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.brand50,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6)),
                          ),
                          onPressed: onOpen360,
                          icon: const Icon(Icons.insights_rounded,
                              size: 17, color: AppColors.brand600),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ...buildProtectedOrActionButtons(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _guardBadge({
    String? tooltip,
    required Color bg,
    required Color border,
    required Color fg,
    IconData? icon,
    required String label,
  }) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: fg),
          ),
        ],
      ),
    );
    return tooltip == null ? child : Tooltip(message: tooltip, child: child);
  }
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.role,
    required this.title,
    required this.desc,
    required this.isSelected,
    required this.onTap,
  });

  final UserRole role;
  final String title;
  final String desc;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEEF2FF) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? const Color(0xFF6366F1) : AppColors.line,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? const Color(0xFF4F46E5) : AppColors.ink4,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: isSelected ? const Color(0xFF312E81) : AppColors.ink1,
                    ),
                  ),
                  Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
