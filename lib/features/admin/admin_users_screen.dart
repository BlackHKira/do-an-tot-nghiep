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
part 'admin_users_screen_sections.dart';
part 'admin_users_screen_dialogs.dart';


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

  void _updateState(VoidCallback fn) => setState(fn);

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

