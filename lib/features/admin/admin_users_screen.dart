// lib/features/admin/admin_users_screen.dart
// Màn hình Quản lý Người dùng, Phân quyền & Hồ sơ Khách hàng 360° (Stitch UC-20).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
  final Set<String> _selectedUids = {};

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
      backgroundColor: AppColors.emerald,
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

  bool _isManageable(
    UserProfile user, {
    required String currentAdminUid,
    required bool isCallerRootAdmin,
  }) {
    if (user.isRootAdmin) return false;
    if (user.uid == currentAdminUid) return false;
    if (user.role == UserRole.admin && !isCallerRootAdmin) return false;
    return true;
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
          backgroundColor: AppColors.card,
          surfaceTintColor: Colors.transparent,
          insetPadding: adminDialogInsetPadding(dialogCtx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: adminDialogTitle(
            Icons.manage_accounts_rounded,
            AppColors.navyPrimary,
            'Phân quyền tài khoản',
            iconSize: 24,
            fontSize: 18,
          ),
          content: adminDialogBody(
            maxWidth: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tài khoản: ${user.email}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Chọn vai trò mới:',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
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
                  decoration: adminInputDecoration(
                    label: 'Lý do phân quyền (ghi vào audit log)',
                    hint: 'VD: Nâng quyền nhân viên kinh doanh mới...',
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
                Navigator.pop(dialogCtx);
                if (selectedRole == user.role) return;
                await runAdminActorAction<void>(
                  ref: ref,
                  context: context,
                  errorPrefix: 'Lỗi khi đổi quyền',
                  successMessage:
                      'Đã cập nhật vai trò cho ${user.email} thành ${selectedRole.name.toUpperCase()}.',
                  successColor: AppColors.emerald,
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

  void _openBulkRoleDialog(
    List<UserProfile> targets, {
    required bool isCallerRootAdmin,
  }) {
    UserRole selectedRole = UserRole.seller;
    final reasonCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          surfaceTintColor: Colors.transparent,
          insetPadding: adminDialogInsetPadding(dialogCtx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: adminDialogTitle(
            Icons.group_add_rounded,
            AppColors.navyPrimary,
            'Đổi vai trò hàng loạt (${targets.length})',
          ),
          content: adminDialogBody(
            maxWidth: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Áp dụng cho ${targets.length} tài khoản đã chọn:',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                for (final (role, title, desc, enabled) in [
                  (
                    UserRole.customer,
                    'Customer (Khách hàng)',
                    'Quyền mua sắm & quản lý đơn cá nhân.',
                    true,
                  ),
                  (
                    UserRole.seller,
                    'Seller (Vận hành Hub)',
                    'Quyền xử lý đơn, sản phẩm và tồn kho.',
                    true,
                  ),
                  (
                    UserRole.admin,
                    'Admin (Quản trị hệ thống)',
                    isCallerRootAdmin
                        ? 'Toàn quyền quản trị hệ thống.'
                        : 'Chỉ Super Admin gốc mới được bổ nhiệm.',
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
                const SizedBox(height: 6),
                TextField(
                  controller: reasonCtrl,
                  decoration: adminInputDecoration(
                    label: 'Lý do đổi quyền hàng loạt (ghi Audit Log)',
                    hint: 'VD: Phân bổ nhân sự chi nhánh mới...',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              style: adminPrimaryButtonStyle(),
              onPressed: () async {
                final reason = reasonCtrl.text;
                Navigator.pop(dialogCtx);
                await runAdminActorAction<void>(
                  ref: ref,
                  context: context,
                  successMessage:
                      'Đã cập nhật vai trò ${selectedRole.name.toUpperCase()} cho ${targets.length} tài khoản.',
                  action: (uid, email) async {
                    final repo = ref.read(adminRepositoryProvider);
                    for (final target in targets) {
                      if (target.role == selectedRole) continue;
                      await repo.changeUserRole(
                        targetUid: target.uid,
                        targetEmail: target.email,
                        oldRole: target.role,
                        newRole: selectedRole,
                        reason: reason,
                        adminUid: uid,
                        adminEmail: email,
                      );
                    }
                    if (mounted) setState(() => _selectedUids.clear());
                  },
                );
              },
              child: const Text('Áp dụng hàng loạt'),
            ),
          ],
        ),
      ),
    ).whenComplete(reasonCtrl.dispose);
  }

  void _openBulkLockDialog(List<UserProfile> targets, {required bool lock}) {
    final reasonCtrl = TextEditingController();
    final accent = lock ? AppColors.crimson : AppColors.emerald;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(dialogCtx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          lock ? Icons.block_rounded : Icons.lock_open_rounded,
          accent,
          lock
              ? 'Khóa ${targets.length} tài khoản'
              : 'Mở khóa ${targets.length} tài khoản',
        ),
        content: adminDialogBody(
          maxWidth: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lock
                    ? 'Tất cả ${targets.length} tài khoản đã chọn sẽ bị chặn đăng nhập cho đến khi được mở khóa.'
                    : 'Mở khóa quyền truy cập cho ${targets.length} tài khoản đã chọn.',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: reasonCtrl,
                decoration: adminInputDecoration(
                  label: 'Lý do thao tác (ghi Audit Log)',
                  hint: lock
                      ? 'VD: Rà soát vi phạm chính sách...'
                      : 'VD: Đã hoàn tất xác minh tài khoản...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(backgroundColor: accent),
            onPressed: () async {
              final reason = reasonCtrl.text;
              Navigator.pop(dialogCtx);
              await runAdminActorAction<void>(
                ref: ref,
                context: context,
                successColor: accent,
                successMessage: lock
                    ? 'Đã khóa ${targets.length} tài khoản.'
                    : 'Đã mở khóa ${targets.length} tài khoản.',
                action: (uid, email) async {
                  final repo = ref.read(adminRepositoryProvider);
                  for (final target in targets) {
                    if (target.isActive != lock) continue;
                    await repo.toggleUserActive(
                      targetUid: target.uid,
                      targetEmail: target.email,
                      currentActive: target.isActive,
                      reason: reason,
                      adminUid: uid,
                      adminEmail: email,
                    );
                  }
                  if (mounted) setState(() => _selectedUids.clear());
                },
              );
            },
            child: Text(lock ? 'Khóa ngay' : 'Mở khóa ngay'),
          ),
        ],
      ),
    ).whenComplete(reasonCtrl.dispose);
  }

  void _openToggleActiveDialog(UserProfile user) {
    final nextActive = !user.isActive;
    final reasonCtrl = TextEditingController();
    final accent = nextActive ? AppColors.emerald : AppColors.crimson;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(dialogCtx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          nextActive ? Icons.lock_open_rounded : Icons.lock_rounded,
          accent,
          nextActive ? 'Mở khóa tài khoản' : 'Khóa tài khoản',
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
                nextActive
                    ? 'Bạn có chắc chắn muốn mở khóa cho tài khoản ${user.email}?'
                    : 'Khi bị khóa, người dùng ${user.email} sẽ không thể đăng nhập hoặc thực hiện bất kỳ giao dịch nào trên hệ thống.',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonCtrl,
                decoration: adminInputDecoration(
                  label: 'Lý do thao tác (ghi vào audit log)',
                  hint: nextActive
                      ? 'VD: Khách đã xác minh danh tính...'
                      : 'VD: Nghi vấn gian lận đơn hàng...',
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
            style: adminPrimaryButtonStyle(backgroundColor: accent),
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
      backgroundColor: AppColors.canvas,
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

          final customerCount =
              users.where((u) => u.role == UserRole.customer).length;
          final sellerCount =
              users.where((u) => u.role == UserRole.seller).length;
          final adminCount =
              users.where((u) => u.role == UserRole.admin).length;
          final lockedCount = users.where((u) => !u.isActive).length;
          final activeCount = users.length - lockedCount;
          final loyalCount = users.where((u) {
            if (u.role != UserRole.customer) return false;
            final st = statsMap[u.uid];
            return st != null && st.validSpent >= 5000000;
          }).length;

          final filtered = _filterAndSort(users, statsMap);
          final selectableFiltered = filtered
              .where((u) => _isManageable(
                    u,
                    currentAdminUid: currentAdminUid,
                    isCallerRootAdmin: isCallerRootAdmin,
                  ))
              .toList();
          final selectedTargets = users
              .where((u) =>
                  _selectedUids.contains(u.uid) &&
                  _isManageable(
                    u,
                    currentAdminUid: currentAdminUid,
                    isCallerRootAdmin: isCallerRootAdmin,
                  ))
              .toList();
          final allSelectableChecked = selectableFiltered.isNotEmpty &&
              selectableFiltered.every((u) => _selectedUids.contains(u.uid));

          final isMobile = MediaQuery.sizeOf(context).width < 600;

          return ListView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            children: [
              AdminPageHeader(
                breadcrumbs: const [
                  'HỆ THỐNG QUẢN TRỊ',
                  'PHÂN HỆ ADMIN (UC-20)',
                  'USERS & CUSTOMER 360°',
                ],
                title: 'Quản lý Người dùng & Hồ sơ 360°',
                subtitle:
                    'Quản lý ${users.length} tài khoản người dùng, phân cấp vai trò RBAC (Customer, Seller, Admin), kiểm soát khóa an toàn và khai thác hồ sơ 360°.',
                actions: [
                  OutlinedButton.icon(
                    onPressed: filtered.isEmpty
                        ? null
                        : () => _exportUsersCsv(filtered, statsMap),
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text(
                      'Xuất CSV Người dùng',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: adminOutlinedButtonStyle(),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      try {
                        context.go('/admin/audit-logs');
                      } catch (_) {}
                    },
                    icon: const Icon(Icons.history_edu_rounded, size: 18),
                    label: const Text(
                      'Nhật ký Phân quyền',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: adminOutlinedButtonStyle(
                      foregroundColor: AppColors.navyPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (_, constraints) {
                  final isWide = constraints.maxWidth > 760;
                  final w4 = isWide
                      ? (constraints.maxWidth - 36) / 4
                      : (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      AppMetricCard(
                        title: 'TỔNG NGƯỜI DÙNG',
                        value: '${users.length}',
                        subtitle: '$activeCount hoạt động • $lockedCount bị khóa',
                        subtitleColor: lockedCount > 0
                            ? AppColors.crimson
                            : AppColors.emerald,
                        icon: Icons.people_alt_rounded,
                        color: AppColors.navyPrimary,
                        iconBgColor: AppColors.surfaceLow,
                        width: w4,
                        iconOnRight: true,
                      ),
                      AppMetricCard(
                        title: 'KHÁCH HÀNG',
                        value: '$customerCount',
                        subtitle: '$loyalCount VIP / Thân thiết',
                        subtitleColor: AppColors.flame,
                        icon: Icons.shopping_bag_outlined,
                        color: AppColors.emerald,
                        iconBgColor: AppColors.emeraldBg,
                        width: w4,
                        iconOnRight: true,
                      ),
                      AppMetricCard(
                        title: 'VẬN HÀNH SELLER',
                        value: '$sellerCount',
                        subtitle: 'Nhân sự xử lý đơn & kho',
                        icon: Icons.storefront_rounded,
                        color: AppColors.flame,
                        iconBgColor: AppColors.flameSoft.withValues(alpha: 0.65),
                        width: w4,
                        iconOnRight: true,
                      ),
                      AppMetricCard(
                        title: 'QUẢN TRỊ ADMIN',
                        value: '$adminCount',
                        subtitle: 'Kiểm toán Audit bắt buộc',
                        icon: Icons.verified_user_outlined,
                        color: AppColors.tertiary,
                        iconBgColor: AppColors.primaryFixed,
                        width: w4,
                        iconOnRight: true,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: adminCardDecoration(radius: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (key, label, accent) in [
                          ('all', 'Tất cả (${users.length})', null),
                          ('customer', 'Khách hàng ($customerCount)', null),
                          ('loyal', 'Thân thiết / VIP ($loyalCount)', AppColors.flame),
                          ('seller', 'Vận hành Seller ($sellerCount)', null),
                          ('admin', 'Quản trị Admin ($adminCount)', null),
                          ('locked', 'Tài khoản bị khóa ($lockedCount)', AppColors.crimson),
                        ])
                          AppFilterChip(
                            label: label,
                            isSelected: _selectedRoleFilter == key,
                            selectedColor: accent,
                            onTap: () => setState(() => _selectedRoleFilter = key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (_, constraints) {
                        final stackControls = constraints.maxWidth < 820;
                        final searchField = TextField(
                          decoration: adminInputDecoration(
                            hint: 'Tìm theo Email, Họ tên, SĐT hoặc UID...',
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.onSurfaceVariant,
                            ),
                            isDense: true,
                          ),
                          onChanged: (val) => setState(() => _searchQuery = val),
                        );
                        final dropdowns = Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _DropdownPill<String>(
                              value: _selectedTierFilter,
                              items: const [
                                DropdownMenuItem(
                                  value: 'all',
                                  child: Text('Hạng: Tất cả',
                                      style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'vip',
                                  child: Text('💎 VIP Kim Cương',
                                      style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'gold',
                                  child: Text('👑 Hạng Vàng',
                                      style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'silver',
                                  child: Text('🥈 Hạng Bạc',
                                      style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'member',
                                  child: Text('Thành viên',
                                      style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'newbie',
                                  child: Text('Khách mới',
                                      style: TextStyle(fontSize: 12.5)),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedTierFilter = v);
                                }
                              },
                            ),
                            _DropdownPill<String>(
                              value: _sortMode,
                              items: const [
                                DropdownMenuItem(
                                  value: 'default',
                                  child: Text('Sắp xếp: Mặc định',
                                      style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'spent_desc',
                                  child: Text('Chi tiêu cao nhất',
                                      style: TextStyle(fontSize: 12.5)),
                                ),
                                DropdownMenuItem(
                                  value: 'orders_desc',
                                  child: Text('Nhiều đơn hàng nhất',
                                      style: TextStyle(fontSize: 12.5)),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _sortMode = v);
                              },
                            ),
                          ],
                        );
                        if (stackControls) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              searchField,
                              const SizedBox(height: 10),
                              dropdowns,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: searchField),
                            const SizedBox(width: 12),
                            dropdowns,
                          ],
                        );
                      },
                    ),
                    if (selectedTargets.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.primaryFixed),
                        ),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.navyPrimary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Đang chọn ${selectedTargets.length} / ${users.length} người dùng',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _openBulkRoleDialog(
                                    selectedTargets,
                                    isCallerRootAdmin: isCallerRootAdmin,
                                  ),
                                  icon: const Icon(
                                    Icons.manage_accounts_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Đổi vai trò hàng loạt',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: adminOutlinedButtonStyle(
                                    foregroundColor: AppColors.navyPrimary,
                                    borderColor: AppColors.primaryFixed,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _openBulkLockDialog(
                                    selectedTargets,
                                    lock: selectedTargets.any((u) => u.isActive),
                                  ),
                                  icon: Icon(
                                    selectedTargets.any((u) => u.isActive)
                                        ? Icons.block_rounded
                                        : Icons.lock_open_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    selectedTargets.any((u) => u.isActive)
                                        ? 'Khóa tài khoản'
                                        : 'Mở khóa tài khoản',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: adminOutlinedButtonStyle(
                                    foregroundColor: AppColors.crimson,
                                    backgroundColor: AppColors.crimsonBg,
                                    borderColor: AppColors.crimson.withValues(alpha: 0.25),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      setState(() => _selectedUids.clear()),
                                  child: const Text('Bỏ chọn'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: adminCardDecoration(radius: 14),
                child: filtered.isEmpty
                    ? const AppEmptyState(
                        icon: Icons.people_outline,
                        title: 'Không tìm thấy người dùng phù hợp.',
                      )
                    : LayoutBuilder(
                        builder: (_, constraints) {
                          final isCompact = constraints.maxWidth < 760;
                          return Column(
                            children: [
                              if (!isCompact)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: AppColors.canvas,
                                    border: Border(
                                      bottom: BorderSide(color: AppColors.line),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 38,
                                        child: Checkbox(
                                          value: allSelectableChecked,
                                          tristate: !allSelectableChecked &&
                                              selectableFiltered.any((u) =>
                                                  _selectedUids.contains(u.uid)),
                                          activeColor: AppColors.navyPrimary,
                                          onChanged: selectableFiltered.isEmpty
                                              ? null
                                              : (checked) {
                                                  setState(() {
                                                    for (final u in selectableFiltered) {
                                                      if (checked == true) {
                                                        _selectedUids.add(u.uid);
                                                      } else {
                                                        _selectedUids.remove(u.uid);
                                                      }
                                                    }
                                                  });
                                                },
                                        ),
                                      ),
                                      const Expanded(
                                        flex: 3,
                                        child: Text('NGƯỜI DÙNG & ĐỊNH DANH',
                                            style: _colStyle),
                                      ),
                                      const Expanded(
                                        flex: 2,
                                        child: Text('SỐ ĐIỆN THOẠI', style: _colStyle),
                                      ),
                                      const Expanded(
                                        flex: 2,
                                        child: Text('VAI TRÒ (RBAC)', style: _colStyle),
                                      ),
                                      const Expanded(
                                        flex: 2,
                                        child: Text('HẠNG & CHI TIÊU', style: _colStyle),
                                      ),
                                      const Expanded(
                                        flex: 2,
                                        child: Text('TRẠNG THÁI', style: _colStyle),
                                      ),
                                      const SizedBox(
                                        width: 265,
                                        child: Text(
                                          'THAO TÁC',
                                          style: _colStyle,
                                          textAlign: TextAlign.right,
                                        ),
                                      ),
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
                                  isSelected:
                                      _selectedUids.contains(filtered[i].uid),
                                  canSelect: _isManageable(
                                    filtered[i],
                                    currentAdminUid: currentAdminUid,
                                    isCallerRootAdmin: isCallerRootAdmin,
                                  ),
                                  onToggleSelect: (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedUids.add(filtered[i].uid);
                                      } else {
                                        _selectedUids.remove(filtered[i].uid);
                                      }
                                    });
                                  },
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
    fontSize: 11.5,
    fontWeight: FontWeight.w800,
    color: AppColors.onSurfaceVariant,
    letterSpacing: 0.4,
  );
}

class _DropdownPill<T> extends StatelessWidget {
  const _DropdownPill({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          isDense: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    );
  }
}

class _UserTableRow extends StatelessWidget {
  const _UserTableRow({
    required this.user,
    required this.stats,
    required this.isLast,
    required this.isCompact,
    required this.isSelected,
    required this.canSelect,
    required this.onToggleSelect,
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
  final bool isSelected;
  final bool canSelect;
  final ValueChanged<bool?> onToggleSelect;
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
        ? AppColors.amberWarn
        : switch (user.role) {
            UserRole.admin => AppColors.tertiary,
            UserRole.seller => AppColors.emerald,
            UserRole.customer => AppColors.navyPrimary,
          };
    final roleBg = isRootTarget
        ? AppColors.amberBg
        : switch (user.role) {
            UserRole.admin => AppColors.primaryFixed,
            UserRole.seller => AppColors.emeraldBg,
            UserRole.customer => AppColors.surfaceLow,
          };
    final roleText = isRootTarget
        ? '👑 SUPER ADMIN'
        : switch (user.role) {
            UserRole.admin => 'Admin',
            UserRole.seller => 'Seller',
            UserRole.customer => 'Customer',
          };

    final avatar = Container(
      width: isCompact ? 36 : 38,
      height: isCompact ? 36 : 38,
      decoration: BoxDecoration(
        color: roleBg,
        shape: BoxShape.circle,
        border: Border.all(color: roleColor.withValues(alpha: 0.2)),
      ),
      alignment: Alignment.center,
      child: Text(
        user.displayName.isNotEmpty
            ? user.displayName[0].toUpperCase()
            : (user.email.isNotEmpty ? user.email[0].toUpperCase() : 'U'),
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: roleColor,
          fontSize: 14,
        ),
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
                  color: AppColors.onSurface,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isSelf) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Bạn',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
        Text(
          user.email,
          style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          'UID: ${user.uid}',
          style: const TextStyle(
            fontSize: 10.5,
            color: AppColors.outline,
            fontFamily: 'monospace',
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final roleBadge = adminPillBadge(
      roleText,
      fg: roleColor,
      bg: roleBg,
      borderColor: roleColor.withValues(alpha: 0.22),
      fontSize: 11.5,
    );

    final statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: user.isActive ? AppColors.emeraldBg : AppColors.crimsonBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: user.isActive ? AppColors.emerald : AppColors.crimson,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            user.isActive ? 'Hoạt động' : 'Đã khóa',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: user.isActive ? AppColors.emerald : AppColors.crimson,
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
    final badgeBg = isInternalZeroOrder ? AppColors.surfaceLow : effTier.bgColor;
    final badgeColor =
        isInternalZeroOrder ? AppColors.onSurfaceVariant : effTier.color;

    List<Widget> buildProtectedOrActionButtons() {
      if (isRootTarget) {
        return [
          _guardBadge(
            tooltip: isCompact
                ? null
                : 'Tài khoản Super Admin gốc (Root) bất khả xâm phạm — không ai được phép khóa hoặc hạ quyền.',
            bg: AppColors.amberBg,
            border: const Color(0xFFFDE68A),
            fg: AppColors.amberWarn,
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
            bg: AppColors.surfaceLow,
            border: AppColors.line,
            fg: AppColors.onSurfaceVariant,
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
            bg: AppColors.primaryFixed,
            border: AppColors.line,
            fg: AppColors.navyPrimary,
            icon: Icons.shield_outlined,
            label: 'Đồng cấp Admin',
          ),
        ];
      }
      return [
        Tooltip(
          message: isCompact ? '' : 'Phân quyền tài khoản',
          child: OutlinedButton.icon(
            style: adminOutlinedButtonStyle(
              foregroundColor: AppColors.navyPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            onPressed: onChangeRole,
            icon: const Icon(Icons.manage_accounts_rounded, size: 15),
            label: const Text(
              'Quyền',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ),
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
                  user.isActive ? AppColors.crimsonBg : AppColors.emeraldBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: onToggleActive,
            icon: Icon(
              user.isActive ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
              size: 17,
              color: user.isActive ? AppColors.crimson : AppColors.emerald,
            ),
          ),
        ),
      ];
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 14 : 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.surfaceLow
            : (!user.isActive
                ? AppColors.crimsonBg.withValues(alpha: 0.28)
                : Colors.transparent),
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.surfaceContainer)),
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
                        const Icon(
                          Icons.phone_outlined,
                          size: 13.5,
                          color: AppColors.outline,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          user.phone.isNotEmpty ? user.phone : 'Chưa cập nhật',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: user.phone.isNotEmpty
                                ? AppColors.onSurface
                                : AppColors.outline,
                          ),
                        ),
                      ],
                    ),
                    if (user.role == UserRole.customer || stats.totalOrders > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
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
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: adminPrimaryButtonStyle(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      onPressed: onOpen360,
                      icon: const Icon(Icons.insights_rounded, size: 15),
                      label: const Text(
                        'Hồ sơ 360°',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                    ...buildProtectedOrActionButtons(),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                SizedBox(
                  width: 38,
                  child: Checkbox(
                    value: isSelected,
                    activeColor: AppColors.navyPrimary,
                    onChanged: canSelect ? onToggleSelect : null,
                  ),
                ),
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
                      color: user.phone.isNotEmpty
                          ? AppColors.onSurface
                          : AppColors.outline,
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
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(999),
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
                              fontWeight: FontWeight.w700,
                              color: AppColors.flame,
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
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: statusBadge,
                  ),
                ),
                SizedBox(
                  width: 265,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Tooltip(
                          message:
                              'Xem hồ sơ Khách hàng 360° (lịch sử đơn, chi tiêu, sổ địa chỉ)',
                          child: ElevatedButton.icon(
                            style: adminPrimaryButtonStyle(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 7,
                              ),
                            ),
                            onPressed: onOpen360,
                            icon: const Icon(Icons.insights_rounded, size: 15),
                            label: const Text(
                              '360°',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        ...buildProtectedOrActionButtons(),
                      ],
                    ),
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg),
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
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surfaceLow : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.navyPrimary : AppColors.line,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppColors.navyPrimary : AppColors.outline,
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
                      color: isSelected
                          ? AppColors.navyPrimary
                          : AppColors.onSurface,
                    ),
                  ),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
