// lib/features/admin/admin_users_screen.dart
// Màn hình Quản lý Người dùng & Phân quyền theo đặc tả §6.1:
// - Quyền 1: Quản lý user (khóa/mở khóa tài khoản is_active)
// - Quyền 4: Gán role cho nhân viên, nâng customer -> seller/admin
// Mọi thao tác đều bắt buộc lưu audit_logs theo quy định.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/user_profile.dart';
import '../../repositories/admin_repository.dart';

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
  String _selectedRoleFilter = 'all'; // all, customer, seller, admin, locked

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(allUsersStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: usersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.errDark, size: 48),
              const SizedBox(height: 12),
              Text('Không tải được danh sách người dùng: $err',
                  style: const TextStyle(color: AppColors.ink1, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(allUsersStreamProvider),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
        data: (users) {
          final currentAuthUser = FirebaseAuth.instance.currentUser;
          final currentAdminUid = currentAuthUser?.uid ?? '';
          final currentAdminEmail = currentAuthUser?.email ?? '';
          final callerProfile = users
              .where((u) => u.uid == currentAdminUid)
              .firstOrNull;
          final isCallerRootAdmin = (callerProfile?.isRootAdmin ?? false) ||
              currentAdminEmail.trim().toLowerCase() == 'admin@demo.com';

          final totalCount = users.length;
          final customerCount = users.where((u) => u.role == UserRole.customer).length;
          final sellerCount = users.where((u) => u.role == UserRole.seller).length;
          final adminCount = users.where((u) => u.role == UserRole.admin).length;
          final lockedCount = users.where((u) => !u.isActive).length;

          // Sắp xếp đưa Super Admin gốc lên đầu danh sách quản trị
          final sortedUsers = [...users]..sort((a, b) {
              if (a.isRootAdmin != b.isRootAdmin) {
                return a.isRootAdmin ? -1 : 1;
              }
              return a.email.compareTo(b.email);
            });

          // Lọc danh sách
          final filtered = sortedUsers.where((u) {
            final q = _searchQuery.toLowerCase();
            final matchText = u.email.toLowerCase().contains(q) ||
                u.displayName.toLowerCase().contains(q) ||
                u.phone.toLowerCase().contains(q) ||
                u.uid.toLowerCase().contains(q);
            if (!matchText) return false;

            if (_selectedRoleFilter == 'customer') return u.role == UserRole.customer;
            if (_selectedRoleFilter == 'seller') return u.role == UserRole.seller;
            if (_selectedRoleFilter == 'admin') return u.role == UserRole.admin;
            if (_selectedRoleFilter == 'locked') return !u.isActive;
            return true;
          }).toList();

          final isMobile = MediaQuery.sizeOf(context).width < 600;
          return ListView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quản lý Người dùng & Phân quyền',
                          style: TextStyle(
                            fontSize: isMobile ? 20 : 24,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Khóa/mở khóa tài khoản, gán vai trò nhân viên và nâng quyền Khách hàng ↔ Người bán ↔ Quản trị viên.',
                          style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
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
                        title: 'TỔNG NGƯỜI DÙNG',
                        value: '$totalCount',
                        icon: Icons.people_alt_rounded,
                        color: const Color(0xFF3B82F6),
                        width: isWide ? (constraints.maxWidth - 48) / 5 : (constraints.maxWidth - 12) / 2,
                      ),
                      _MetricCard(
                        title: 'KHÁCH HÀNG',
                        value: '$customerCount',
                        icon: Icons.person_rounded,
                        color: const Color(0xFF10B981),
                        width: isWide ? (constraints.maxWidth - 48) / 5 : (constraints.maxWidth - 12) / 2,
                      ),
                      _MetricCard(
                        title: 'NHÂN VIÊN (SELLER)',
                        value: '$sellerCount',
                        icon: Icons.store_rounded,
                        color: const Color(0xFFF59E0B),
                        width: isWide ? (constraints.maxWidth - 48) / 5 : (constraints.maxWidth - 12) / 2,
                      ),
                      _MetricCard(
                        title: 'QUẢN TRỊ (ADMIN)',
                        value: '$adminCount',
                        icon: Icons.shield_rounded,
                        color: const Color(0xFF8B5CF6),
                        width: isWide ? (constraints.maxWidth - 48) / 5 : (constraints.maxWidth - 12) / 2,
                      ),
                      _MetricCard(
                        title: 'ĐANG BỊ KHÓA',
                        value: '$lockedCount',
                        icon: Icons.lock_person_rounded,
                        color: const Color(0xFFEF4444),
                        width: isWide ? (constraints.maxWidth - 48) / 5 : constraints.maxWidth,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),

              // Search & Filter Bar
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
                        hintText: 'Tìm theo email, họ tên, số điện thoại hoặc UID...',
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
                            label: 'Tất cả ($totalCount)',
                            isSelected: _selectedRoleFilter == 'all',
                            onTap: () => setState(() => _selectedRoleFilter = 'all'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Khách hàng ($customerCount)',
                            isSelected: _selectedRoleFilter == 'customer',
                            onTap: () => setState(() => _selectedRoleFilter = 'customer'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Nhân viên ($sellerCount)',
                            isSelected: _selectedRoleFilter == 'seller',
                            onTap: () => setState(() => _selectedRoleFilter = 'seller'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Quản trị viên ($adminCount)',
                            isSelected: _selectedRoleFilter == 'admin',
                            onTap: () => setState(() => _selectedRoleFilter = 'admin'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Đang khóa ($lockedCount)',
                            isSelected: _selectedRoleFilter == 'locked',
                            onTap: () => setState(() => _selectedRoleFilter = 'locked'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Users Table / Mobile Cards
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: filtered.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: Text(
                            'Không tìm thấy người dùng phù hợp.',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 15),
                          ),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final isCompact = constraints.maxWidth < 740;
                          return Column(
                            children: [
                              if (!isCompact)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                                    border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                                  ),
                                  child: const Row(
                                    children: [
                                      Expanded(flex: 3, child: Text('NGƯỜI DÙNG / EMAIL', style: _colStyle)),
                                      Expanded(flex: 2, child: Text('SỐ ĐIỆN THOẠI', style: _colStyle)),
                                      Expanded(flex: 2, child: Text('VAI TRÒ (ROLE)', style: _colStyle)),
                                      Expanded(flex: 2, child: Text('TRẠNG THÁI', style: _colStyle)),
                                      SizedBox(width: 170, child: Text('THAO TÁC', style: _colStyle)),
                                    ],
                                  ),
                                ),
                              for (int i = 0; i < filtered.length; i++)
                                _UserTableRow(
                                  user: filtered[i],
                                  isLast: i == filtered.length - 1,
                                  isCompact: isCompact,
                                  currentAdminUid: currentAdminUid,
                                  isCallerRootAdmin: isCallerRootAdmin,
                                  onChangeRole: () => _openChangeRoleDialog(
                                    filtered[i],
                                    isCallerRootAdmin: isCallerRootAdmin,
                                  ),
                                  onToggleActive: () => _openToggleActiveDialog(filtered[i]),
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
    color: Color(0xFF64748B),
    letterSpacing: 0.5,
  );

  void _openChangeRoleDialog(
    UserProfile user, {
    required bool isCallerRootAdmin,
  }) {
    UserRole selectedRole = user.role;
    final reasonCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  const Icon(Icons.manage_accounts_rounded, color: Color(0xFF4F46E5), size: 28),
                  const SizedBox(width: 10),
                  const Text('Phân quyền tài khoản', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                ],
              ),
              content: SizedBox(
                width: 480,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tài khoản: ${user.email}', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
                    const SizedBox(height: 16),
                    const Text('Chọn vai trò mới:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF475569))),
                    const SizedBox(height: 8),
                    _RoleOption(
                      role: UserRole.customer,
                      title: 'Customer (Khách hàng)',
                      desc: 'Mua hàng, quản lý đơn cá nhân, chat tư vấn AI.',
                      isSelected: selectedRole == UserRole.customer,
                      onTap: () => setDialogState(() => selectedRole = UserRole.customer),
                    ),
                    const SizedBox(height: 8),
                    _RoleOption(
                      role: UserRole.seller,
                      title: 'Seller (Nhân viên bán hàng)',
                      desc: 'Quản lý đơn, sản phẩm, điều chỉnh kho, xác nhận thanh toán.',
                      isSelected: selectedRole == UserRole.seller,
                      onTap: () => setDialogState(() => selectedRole = UserRole.seller),
                    ),
                    const SizedBox(height: 8),
                    _RoleOption(
                      role: UserRole.admin,
                      title: isCallerRootAdmin
                          ? 'Admin (Quản trị viên toàn hệ thống)'
                          : 'Admin (Chỉ Super Admin gốc được bổ nhiệm)',
                      desc: isCallerRootAdmin
                          ? 'Toàn quyền: phân quyền, cửa hàng, break-glass, audit log.'
                          : 'Bạn đang là Admin được cấp quyền nên chỉ được phân quyền Customer ↔ Seller.',
                      isSelected: selectedRole == UserRole.admin,
                      onTap: isCallerRootAdmin
                          ? () => setDialogState(() => selectedRole = UserRole.admin)
                          : () {},
                    ),
                    const SizedBox(height: 16),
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
                  child: const Text('Hủy', style: TextStyle(color: Color(0xFF64748B))),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () async {
                    if (selectedRole == user.role) {
                      Navigator.pop(dialogCtx);
                      return;
                    }
                    final currentAdmin = FirebaseAuth.instance.currentUser;
                    final adminUid = currentAdmin?.uid ?? 'admin';
                    final adminEmail = currentAdmin?.email ?? 'admin@demo.com';

                    Navigator.pop(dialogCtx);
                    try {
                      await ref.read(adminRepositoryProvider).changeUserRole(
                            targetUid: user.uid,
                            targetEmail: user.email,
                            oldRole: user.role,
                            newRole: selectedRole,
                            reason: reasonCtrl.text,
                            adminUid: adminUid,
                            adminEmail: adminEmail,
                          );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Đã cập nhật vai trò cho ${user.email} thành ${selectedRole.name.toUpperCase()}.'),
                            backgroundColor: const Color(0xFF10B981),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Lỗi khi đổi quyền: $e'), backgroundColor: Colors.red),
                        );
                      }
                    }
                  },
                  child: const Text('Xác nhận đổi quyền'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openToggleActiveDialog(UserProfile user) {
    final nextActive = !user.isActive;
    final reasonCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(
                nextActive ? Icons.lock_open_rounded : Icons.lock_rounded,
                color: nextActive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                size: 28,
              ),
              const SizedBox(width: 10),
              Text(
                nextActive ? 'Mở khóa tài khoản' : 'Khóa tài khoản',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nextActive
                      ? 'Bạn có chắc chắn muốn mở khóa cho tài khoản ${user.email}?'
                      : 'Khi bị khóa, người dùng ${user.email} sẽ không thể đăng nhập hoặc thực hiện bất kỳ giao dịch nào trên hệ thống.',
                  style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonCtrl,
                  decoration: InputDecoration(
                    labelText: 'Lý do thao tác (ghi vào audit log)',
                    hintText: nextActive ? 'VD: Khách đã xác minh danh tính...' : 'VD: Nghi vấn gian lận đơn hàng...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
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
                backgroundColor: nextActive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                final currentAdmin = FirebaseAuth.instance.currentUser;
                final adminUid = currentAdmin?.uid ?? 'admin';
                final adminEmail = currentAdmin?.email ?? 'admin@demo.com';

                Navigator.pop(dialogCtx);
                try {
                  await ref.read(adminRepositoryProvider).toggleUserActive(
                        targetUid: user.uid,
                        targetEmail: user.email,
                        currentActive: user.isActive,
                        reason: reasonCtrl.text,
                        adminUid: adminUid,
                        adminEmail: adminEmail,
                      );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(nextActive
                            ? 'Đã mở khóa tài khoản ${user.email}.'
                            : 'Đã khóa tài khoản ${user.email}.'),
                        backgroundColor: nextActive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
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
              child: Text(nextActive ? 'Mở khóa ngay' : 'Khóa tài khoản'),
            ),
          ],
        );
      },
    );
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

class _UserTableRow extends StatelessWidget {
  const _UserTableRow({
    required this.user,
    required this.isLast,
    this.isCompact = false,
    required this.currentAdminUid,
    required this.isCallerRootAdmin,
    required this.onChangeRole,
    required this.onToggleActive,
  });

  final UserProfile user;
  final bool isLast;
  final bool isCompact;
  final String currentAdminUid;
  final bool isCallerRootAdmin;
  final VoidCallback onChangeRole;
  final VoidCallback onToggleActive;

  @override
  Widget build(BuildContext context) {
    final isSelf = user.uid == currentAdminUid;
    final isRootTarget = user.isRootAdmin;
    final isPeerAdminBlocked =
        !isRootTarget && !isSelf && user.role == UserRole.admin && !isCallerRootAdmin;

    final roleColor = isRootTarget
        ? const Color(0xFFD97706)
        : switch (user.role) {
            UserRole.admin => const Color(0xFF8B5CF6),
            UserRole.seller => const Color(0xFF059669),
            UserRole.customer => const Color(0xFF2563EB),
          };

    final roleBg = roleColor.withOpacity(0.12);
    final roleText = isRootTarget
        ? '👑 SUPER ADMIN (Gốc)'
        : switch (user.role) {
            UserRole.admin => 'ADMIN (Quản trị)',
            UserRole.seller => 'SELLER (Nhân viên)',
            UserRole.customer => 'CUSTOMER (Khách)',
          };

    if (isCompact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: user.isActive ? Colors.transparent : const Color(0xFFFEF2F2),
          border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: roleBg,
                  child: Text(
                    user.displayName.isNotEmpty
                        ? user.displayName[0].toUpperCase()
                        : (user.email.isNotEmpty ? user.email[0].toUpperCase() : 'U'),
                    style: TextStyle(fontWeight: FontWeight.bold, color: roleColor, fontSize: 14),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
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
                                color: Color(0xFF0F172A),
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
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: user.isActive ? const Color(0xFFECFDF5) : const Color(0xFFFEE2E2),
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
                      const SizedBox(width: 5),
                      Text(
                        user.isActive ? 'Hoạt động' : 'Đã khóa',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: user.isActive ? const Color(0xFF047857) : const Color(0xFFB91C1C),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: roleBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        roleText,
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: roleColor),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.phone_outlined, size: 13.5, color: Color(0xFF94A3B8)),
                        const SizedBox(width: 4),
                        Text(
                          user.phone.isNotEmpty ? user.phone : 'Chưa cập nhật',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: user.phone.isNotEmpty ? const Color(0xFF334155) : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (isRootTarget)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified_user_rounded, size: 15, color: Color(0xFFB45309)),
                        SizedBox(width: 5),
                        Text(
                          'Bảo vệ gốc',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (isSelf)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Text(
                      'Đang đăng nhập',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  )
                else if (isPeerAdminBlocked)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E8FF),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFD8B4FE)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shield_outlined, size: 15, color: Color(0xFF6B21A8)),
                        SizedBox(width: 5),
                        Text(
                          'Đồng cấp Admin',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF6B21A8),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: onChangeRole,
                        icon: const Icon(Icons.manage_accounts_rounded, size: 16, color: Color(0xFF4338CA)),
                        label: const Text('Quyền', style: TextStyle(fontSize: 12, color: Color(0xFF4338CA), fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                        padding: const EdgeInsets.all(6),
                        style: IconButton.styleFrom(
                          backgroundColor: user.isActive ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: onToggleActive,
                        icon: Icon(
                          user.isActive ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
                          size: 17,
                          color: user.isActive ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: user.isActive ? Colors.transparent : const Color(0xFFFEF2F2),
        border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          // User Info
          Expanded(
            flex: 3,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: roleBg,
                  child: Text(
                    user.displayName.isNotEmpty
                        ? user.displayName[0].toUpperCase()
                        : (user.email.isNotEmpty ? user.email[0].toUpperCase() : 'U'),
                    style: TextStyle(fontWeight: FontWeight.bold, color: roleColor, fontSize: 14),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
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
                                color: Color(0xFF0F172A),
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
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Phone
          Expanded(
            flex: 2,
            child: Text(
              user.phone.isNotEmpty ? user.phone : 'Chưa cập nhật',
              style: TextStyle(
                fontSize: 13,
                color: user.phone.isNotEmpty ? const Color(0xFF334155) : const Color(0xFF94A3B8),
              ),
            ),
          ),

          // Role Badge
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: roleBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  roleText,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: roleColor),
                ),
              ),
            ),
          ),

          // Status Badge
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: user.isActive ? const Color(0xFFECFDF5) : const Color(0xFFFEE2E2),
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
                        color: user.isActive ? const Color(0xFF047857) : const Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Actions
          SizedBox(
            width: 170,
            child: isRootTarget
                ? Align(
                    alignment: Alignment.centerRight,
                    child: Tooltip(
                      message:
                          'Tài khoản Super Admin gốc (Root) bất khả xâm phạm — không ai được phép khóa hoặc hạ quyền.',
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.verified_user_rounded, size: 15, color: Color(0xFFB45309)),
                            SizedBox(width: 5),
                            Text(
                              'Bảo vệ gốc',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : isSelf
                    ? Align(
                        alignment: Alignment.centerRight,
                        child: Tooltip(
                          message:
                              'Không thể tự khóa hoặc tự hạ quyền của chính tài khoản đang đăng nhập.',
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: const Text(
                              'Đang đăng nhập',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ),
                      )
                    : isPeerAdminBlocked
                        ? Align(
                            alignment: Alignment.centerRight,
                            child: Tooltip(
                              message:
                                  'Chỉ Super Admin gốc (admin@demo.com) mới có quyền khóa hoặc thay đổi vai trò của Quản trị viên khác.',
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3E8FF),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFFD8B4FE)),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.shield_outlined, size: 15, color: Color(0xFF6B21A8)),
                                    SizedBox(width: 5),
                                    Text(
                                      'Đồng cấp Admin',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF6B21A8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Tooltip(
                                message: 'Phân quyền tài khoản',
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                  ),
                                  onPressed: onChangeRole,
                                  icon: const Icon(Icons.manage_accounts_rounded, size: 16, color: Color(0xFF4338CA)),
                                  label: const Text('Quyền', style: TextStyle(fontSize: 12, color: Color(0xFF4338CA), fontWeight: FontWeight.w600)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Tooltip(
                                message: user.isActive ? 'Khóa tài khoản' : 'Mở khóa tài khoản',
                                child: IconButton(
                                  style: IconButton.styleFrom(
                                    backgroundColor: user.isActive ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                  ),
                                  onPressed: onToggleActive,
                                  icon: Icon(
                                    user.isActive ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
                                    size: 17,
                                    color: user.isActive ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                                  ),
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
            color: isSelected ? const Color(0xFF6366F1) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? const Color(0xFF4F46E5) : const Color(0xFF94A3B8),
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: isSelected ? const Color(0xFF312E81) : const Color(0xFF0F172A))),
                  Text(desc, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
