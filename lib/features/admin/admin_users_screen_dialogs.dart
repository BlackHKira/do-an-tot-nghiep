part of 'admin_users_screen.dart';

extension _AdminUsersScreenDialogs on _AdminUsersScreenState {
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
                    if (mounted) _updateState(() => _selectedUids.clear());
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
                  if (mounted) _updateState(() => _selectedUids.clear());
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

}
