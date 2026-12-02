part of 'admin_users_screen.dart';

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
