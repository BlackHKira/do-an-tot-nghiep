// lib/features/admin/admin_users_screen.dart
// Màn hình Quản lý Người dùng, Phân quyền & Hồ sơ Khách hàng 360° theo đặc tả §6.1:
// - Quyền 1: Quản lý user (khóa/mở khóa tài khoản is_active)
// - Quyền 4: Gán role cho nhân viên, nâng customer -> seller/admin
// - Hồ sơ 360°: thống kê số đơn, tổng chi tiêu hợp lệ, hạng thành viên (Mới/Bạc/Vàng/VIP),
//   tỉ lệ hủy đơn, sổ địa chỉ đã lưu và lịch sử đơn hàng chi tiết; hỗ trợ xuất CSV.
// Mọi thao tác đều bắt buộc lưu audit_logs theo quy định.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/csv_exporter.dart';
import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../models/user_profile.dart';
import '../../repositories/admin_repository.dart';
import '../account/account_screen.dart' show SavedAddress, userAddressesProvider;
import '../seller/seller_providers.dart';

final allUsersStreamProvider = StreamProvider<List<UserProfile>>((ref) {
  return ref.watch(adminRepositoryProvider).allUsersStream();
});

enum _CustomerTier {
  vip('VIP Kim Cương', Color(0xFF7C3AED), Color(0xFFF3E8FF)),
  gold('Hạng Vàng', Color(0xFFB45309), Color(0xFFFEF3C7)),
  silver('Hạng Bạc', Color(0xFF334155), Color(0xFFF1F5F9)),
  member('Thành viên', Color(0xFF0369A1), Color(0xFFE0F2FE)),
  newbie('Khách mới', Color(0xFF64748B), Color(0xFFF8FAFC));

  const _CustomerTier(this.label, this.color, this.bgColor);
  final String label;
  final Color color;
  final Color bgColor;
}

class _UserOrderStats {
  const _UserOrderStats({
    this.totalOrders = 0,
    this.completedOrders = 0,
    this.canceledOrders = 0,
    this.vatOrdersCount = 0,
    this.validSpent = 0,
    this.orders = const [],
  });

  final int totalOrders;
  final int completedOrders;
  final int canceledOrders;
  final int vatOrdersCount;
  final num validSpent;
  final List<Order> orders;

  _CustomerTier get tier {
    if (validSpent >= 50000000) return _CustomerTier.vip;
    if (validSpent >= 20000000) return _CustomerTier.gold;
    if (validSpent >= 5000000) return _CustomerTier.silver;
    if (totalOrders > 0) return _CustomerTier.member;
    return _CustomerTier.newbie;
  }

  CustomerTier effectiveTierFor(UserProfile user) {
    return CustomerTier.fromStats(
      validSpent: validSpent,
      totalOrders: totalOrders,
      tierOverride: user.tierOverride,
    );
  }

  double get completionRate =>
      totalOrders == 0 ? 0 : (completedOrders / totalOrders) * 100;

  double get cancelRate =>
      totalOrders == 0 ? 0 : (canceledOrders / totalOrders) * 100;

  num get averageOrderValue {
    final validCount = orders
        .where((o) =>
            o.status != OrderStatus.canceled &&
            o.paymentStatus != PaymentStatus.refunded)
        .length;
    return validCount == 0 ? 0 : validSpent / validCount;
  }
}

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _searchQuery = '';
  String _selectedRoleFilter = 'all'; // all, customer, seller, admin, locked, loyal
  String _selectedTierFilter = 'all'; // all, vip, gold, silver, member, newbie
  String _sortMode = 'default'; // default, spent_desc, orders_desc

  Map<String, _UserOrderStats> _buildUserStatsMap(List<Order> allOrders) {
    final grouped = <String, List<Order>>{};
    for (final order in allOrders) {
      grouped.putIfAbsent(order.userId, () => []).add(order);
    }
    return grouped.map((uid, list) {
      final sorted = [...list]
        ..sort((a, b) {
          final da = a.createdAt;
          final db = b.createdAt;
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return db.compareTo(da);
        });
      int completed = 0;
      int canceled = 0;
      int vatCount = 0;
      num validSpent = 0;
      for (final o in sorted) {
        if (o.status == OrderStatus.delivered ||
            o.status == OrderStatus.completed) {
          completed++;
        }
        if (o.status == OrderStatus.canceled) {
          canceled++;
        } else if (o.paymentStatus != PaymentStatus.refunded) {
          validSpent += o.total;
        }
        if (o.invoiceInfo?.required == true) {
          vatCount++;
        }
      }
      return MapEntry(
        uid,
        _UserOrderStats(
          totalOrders: sorted.length,
          completedOrders: completed,
          canceledOrders: canceled,
          vatOrdersCount: vatCount,
          validSpent: validSpent,
          orders: sorted,
        ),
      );
    });
  }

  Future<void> _exportUsersCsv(
    List<UserProfile> users,
    Map<String, _UserOrderStats> statsMap,
  ) async {
    final headers = [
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
      final st = statsMap[u.uid] ?? const _UserOrderStats();
      return [
        u.uid,
        u.displayName,
        u.email,
        u.phone,
        u.isRootAdmin ? 'SUPER ADMIN' : u.role.name.toUpperCase(),
        u.isActive ? 'Hoạt động' : 'Đã khoá',
        u.role == UserRole.customer ? st.tier.label : 'Nội bộ',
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          downloaded
              ? 'Đã xuất file CSV ${users.length} người dùng.'
              : 'Đã sao chép bảng CSV người dùng vào bộ nhớ tạm.',
        ),
        backgroundColor: const Color(0xFF10B981),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(allUsersStreamProvider);
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);
    final statsMap = _buildUserStatsMap(ordersAsync.value ?? const <Order>[]);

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
          final currentAuthUser = ref.watch(authStateProvider).value;
          final currentAdminUid = currentAuthUser?.uid ?? '';
          final callerProfile = currentAdminUid.isNotEmpty
              ? users.where((u) => u.uid == currentAdminUid).firstOrNull
              : users.where((u) => u.isRootAdmin).firstOrNull;
          final isCallerRootAdmin = callerProfile?.isRootAdmin ?? false;

          final totalCount = users.length;
          final customerCount = users.where((u) => u.role == UserRole.customer).length;
          final sellerCount = users.where((u) => u.role == UserRole.seller).length;
          final adminCount = users.where((u) => u.role == UserRole.admin).length;
          final lockedCount = users.where((u) => !u.isActive).length;
          final loyalCount = users.where((u) {
            if (u.role != UserRole.customer) return false;
            final st = statsMap[u.uid];
            return st != null && st.validSpent >= 5000000;
          }).length;

          // Sắp xếp theo chế độ đang chọn
          final sortedUsers = [...users]..sort((a, b) {
              if (_sortMode == 'spent_desc') {
                final sa = statsMap[a.uid]?.validSpent ?? 0;
                final sb = statsMap[b.uid]?.validSpent ?? 0;
                final cmp = sb.compareTo(sa);
                if (cmp != 0) return cmp;
              } else if (_sortMode == 'orders_desc') {
                final oa = statsMap[a.uid]?.totalOrders ?? 0;
                final ob = statsMap[b.uid]?.totalOrders ?? 0;
                final cmp = ob.compareTo(oa);
                if (cmp != 0) return cmp;
              }
              if (a.isRootAdmin != b.isRootAdmin) {
                return a.isRootAdmin ? -1 : 1;
              }
              return a.email.compareTo(b.email);
            });

          // Lọc danh sách
          final filtered = sortedUsers.where((u) {
            final q = _searchQuery.toLowerCase();
            final normQ = normalizeSearch(_searchQuery);
            final matchText = u.email.toLowerCase().contains(q) ||
                u.displayName.toLowerCase().contains(q) ||
                (normQ.isNotEmpty &&
                    normalizeSearch(u.displayName).contains(normQ)) ||
                u.phone.toLowerCase().contains(q) ||
                u.uid.toLowerCase().contains(q);
            if (!matchText) return false;

            if (_selectedRoleFilter == 'customer') {
              if (u.role != UserRole.customer) return false;
            }
            if (_selectedRoleFilter == 'seller') {
              if (u.role != UserRole.seller) return false;
            }
            if (_selectedRoleFilter == 'admin') {
              if (u.role != UserRole.admin) return false;
            }
            if (_selectedRoleFilter == 'locked') {
              if (u.isActive) return false;
            }
            if (_selectedRoleFilter == 'loyal') {
              final st = statsMap[u.uid] ?? const _UserOrderStats();
              final effTier = st.effectiveTierFor(u);
              final isLoyal = effTier == CustomerTier.silver ||
                  effTier == CustomerTier.gold ||
                  effTier == CustomerTier.vip;
              if (u.role != UserRole.customer || !isLoyal) return false;
            }
            if (_selectedTierFilter != 'all') {
              final st = statsMap[u.uid] ?? const _UserOrderStats();
              final effTier = st.effectiveTierFor(u);
              if (effTier.name != _selectedTierFilter) return false;
            }
            return true;
          }).toList();

          final isMobile = MediaQuery.sizeOf(context).width < 600;
          return ListView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            children: [
              // Header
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
                          color: const Color(0xFF0F172A),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Xem chi tiêu, hạng thành viên, lịch sử đơn hàng & sổ địa chỉ; khóa/mở khóa và phân quyền tài khoản.',
                        style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: filtered.isEmpty
                        ? null
                        : () => _exportUsersCsv(filtered, statsMap),
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text(
                      'Xuất CSV Người dùng',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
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
                            _FilterChip(
                              label: 'Tất cả ($totalCount)',
                              isSelected: _selectedRoleFilter == 'all',
                              onTap: () => setState(() => _selectedRoleFilter = 'all'),
                            ),
                            _FilterChip(
                              label: 'Khách hàng ($customerCount)',
                              isSelected: _selectedRoleFilter == 'customer',
                              onTap: () => setState(() => _selectedRoleFilter = 'customer'),
                            ),
                            _FilterChip(
                              label: 'Thân thiết / VIP ($loyalCount)',
                              isSelected: _selectedRoleFilter == 'loyal',
                              onTap: () => setState(() => _selectedRoleFilter = 'loyal'),
                            ),
                            _FilterChip(
                              label: 'Nhân viên ($sellerCount)',
                              isSelected: _selectedRoleFilter == 'seller',
                              onTap: () => setState(() => _selectedRoleFilter = 'seller'),
                            ),
                            _FilterChip(
                              label: 'Quản trị viên ($adminCount)',
                              isSelected: _selectedRoleFilter == 'admin',
                              onTap: () => setState(() => _selectedRoleFilter = 'admin'),
                            ),
                            _FilterChip(
                              label: 'Đang khóa ($lockedCount)',
                              isSelected: _selectedRoleFilter == 'locked',
                              onTap: () => setState(() => _selectedRoleFilter = 'locked'),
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
                          final isCompact = constraints.maxWidth < 860;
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
                                      const _UserOrderStats(),
                                  isLast: i == filtered.length - 1,
                                  isCompact: isCompact,
                                  currentAdminUid: currentAdminUid,
                                  isCallerRootAdmin: isCallerRootAdmin,
                                  onOpen360: () => _openCustomer360Dialog(
                                    filtered[i],
                                    statsMap[filtered[i].uid] ??
                                        const _UserOrderStats(),
                                  ),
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
                    Navigator.pop(dialogCtx);
                    try {
                      final (adminUid, adminEmail) =
                          await AdminRepository.readAdminActorFromRef(ref);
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
                Navigator.pop(dialogCtx);
                try {
                  final (adminUid, adminEmail) =
                      await AdminRepository.readAdminActorFromRef(ref);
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

  void _openCustomer360Dialog(UserProfile user, _UserOrderStats stats) {
    showDialog(
      context: context,
      builder: (ctx) => _Customer360Dialog(user: user, stats: stats),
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
    required this.stats,
    required this.isLast,
    this.isCompact = false,
    required this.currentAdminUid,
    required this.isCallerRootAdmin,
    required this.onOpen360,
    required this.onChangeRole,
    required this.onToggleActive,
  });

  final UserProfile user;
  final _UserOrderStats stats;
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
                    if (user.role == UserRole.customer || stats.totalOrders > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: stats.tier.bgColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${stats.tier.label} • ${stats.totalOrders} đơn (${formatPrice(stats.validSpent)})',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: stats.tier.color,
                          ),
                        ),
                      ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                        side: const BorderSide(color: Color(0xFFBFDBFE)),
                        backgroundColor: const Color(0xFFEFF6FF),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      onPressed: onOpen360,
                      icon: const Icon(Icons.insights_rounded, size: 15, color: AppColors.brand600),
                      label: const Text('Hồ sơ', style: TextStyle(fontSize: 12, color: AppColors.brand600, fontWeight: FontWeight.w700)),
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
                    else ...[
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

          // Orders & Tier (360)
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: onOpen360,
              borderRadius: BorderRadius.circular(6),
              child: Builder(
                builder: (context) {
                  final isInternalZeroOrder = user.role != UserRole.customer &&
                      stats.totalOrders == 0 &&
                      user.tierOverride == null;
                  final effTier = stats.effectiveTierFor(user);
                  final badgeLabel = isInternalZeroOrder
                      ? 'Nội bộ hệ thống'
                      : (user.tierOverride != null
                          ? '★ ${effTier.label}'
                          : effTier.label);
                  final badgeBg = isInternalZeroOrder
                      ? const Color(0xFFF1F5F9)
                      : effTier.bgColor;
                  final badgeColor = isInternalZeroOrder
                      ? const Color(0xFF475569)
                      : effTier.color;

                  return Column(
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
                          color: Color(0xFF334155),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  );
                },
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
            width: 215,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Tooltip(
                  message: 'Xem hồ sơ Khách hàng 360° (lịch sử đơn, chi tiêu, sổ địa chỉ)',
                  child: IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFEFF6FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    onPressed: onOpen360,
                    icon: const Icon(Icons.insights_rounded, size: 17, color: AppColors.brand600),
                  ),
                ),
                const SizedBox(width: 6),
                if (isRootTarget)
                  Tooltip(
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
                  )
                else if (isSelf)
                  Tooltip(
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
                  )
                else if (isPeerAdminBlocked)
                  Tooltip(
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
                  )
                else ...[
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
                  const SizedBox(width: 6),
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

class _Customer360Dialog extends ConsumerWidget {
  const _Customer360Dialog({
    required this.user,
    required this.stats,
  });

  final UserProfile user;
  final _UserOrderStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(userAddressesProvider(user.uid));
    final highCancelRisk = stats.totalOrders >= 2 && stats.cancelRate >= 40;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(22, 18, 16, 12),
      title: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: stats.tier.bgColor,
            child: Text(
              user.displayName.isNotEmpty
                  ? user.displayName[0].toUpperCase()
                  : (user.email.isNotEmpty ? user.email[0].toUpperCase() : 'U'),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: stats.tier.color,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      user.displayName.isNotEmpty
                          ? user.displayName
                          : user.email.split('@').first,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: stats.tier.bgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        stats.tier.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: stats.tier.color,
                        ),
                      ),
                    ),
                    if (highCancelRisk)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          '⚠ Tỉ lệ huỷ cao',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${user.email}${user.phone.isNotEmpty ? ' • ${user.phone}' : ''} • UID: ${user.uid}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: SizedBox(
        width: 720,
        height: 500,
        child: ListView(
          children: [
            // 4 KPI Cards
            LayoutBuilder(
              builder: (ctx, c) {
                final itemW = c.maxWidth > 540
                    ? (c.maxWidth - 30) / 4
                    : (c.maxWidth - 10) / 2;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _MiniKpi(
                      width: itemW,
                      label: 'TỔNG ĐƠN HÀNG',
                      value: '${stats.totalOrders} đơn',
                      sub: '${stats.completedOrders} xong • ${stats.canceledOrders} huỷ',
                      color: const Color(0xFF2563EB),
                    ),
                    _MiniKpi(
                      width: itemW,
                      label: 'CHI TIÊU HỢP LỆ',
                      value: formatPrice(stats.validSpent),
                      sub: '${stats.vatOrdersCount} đơn yêu cầu VAT',
                      color: const Color(0xFF10B981),
                    ),
                    _MiniKpi(
                      width: itemW,
                      label: 'HOÀN THÀNH / HUỶ',
                      value: '${stats.completionRate.toStringAsFixed(0)}%',
                      sub: 'Huỷ: ${stats.cancelRate.toStringAsFixed(0)}%',
                      color: highCancelRisk
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF8B5CF6),
                    ),
                    _MiniKpi(
                      width: itemW,
                      label: 'TRUNG BÌNH / ĐƠN',
                      value: formatPrice(stats.averageOrderValue),
                      sub: 'Giá trị đơn hợp lệ',
                      color: const Color(0xFFD97706),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),

            // Thanh tiến độ Hạng thành viên & Đặc cách VIP trong Hồ sơ 360°
            Builder(
              builder: (context) {
                final loyalty = CustomerLoyaltyProgress.fromOrders(
                  stats.orders,
                  tierOverride: user.tierOverride,
                );
                final nextTier = loyalty.nextSpendTier;
                final pct = (loyalty.bracketProgress * 100).round();
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              nextTier != null
                                  ? 'Tiến độ thăng hạng: ${loyalty.currentTier.label} → ${nextTier.label}'
                                  : 'Hạng thành viên: Đã đạt đỉnh VIP Kim Cương',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Text(
                            '$pct%',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: loyalty.currentTier.color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: loyalty.bracketProgress,
                          minHeight: 8,
                          backgroundColor: const Color(0xFFE2E8F0),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            nextTier?.color ?? loyalty.currentTier.color,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        loyalty.progressCalloutText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF475569),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '🎁 Quyền lợi đang hưởng: ${loyalty.currentTier.benefitSummary}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Đặc cách Hạng:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF334155),
                            ),
                          ),
                          for (final opt in <({String? val, String label})>[
                            (val: null, label: 'Tự động theo chi tiêu'),
                            (val: 'silver', label: '🥈 Hạng Bạc'),
                            (val: 'gold', label: '👑 Hạng Vàng'),
                            (val: 'vip', label: '💎 VIP Kim Cương'),
                          ])
                            ActionChip(
                              label: Text(
                                opt.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: user.tierOverride == opt.val
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: user.tierOverride == opt.val
                                      ? Colors.white
                                      : const Color(0xFF334155),
                                ),
                              ),
                              backgroundColor: user.tierOverride == opt.val
                                  ? AppColors.brand600
                                  : Colors.white,
                              side: BorderSide(
                                color: user.tierOverride == opt.val
                                    ? AppColors.brand600
                                    : const Color(0xFFCBD5E1),
                              ),
                              onPressed: () async {
                                final (adminUid, adminEmail) =
                                    await AdminRepository.readAdminActorFromRef(
                                  ref,
                                );
                                await ref
                                    .read(adminRepositoryProvider)
                                    .updateUserTierOverride(
                                      targetUid: user.uid,
                                      targetEmail: user.email,
                                      tierOverride: opt.val,
                                      newTierLabel: opt.label,
                                      reason:
                                          'Admin cập nhật hạng đặc cách trong Hồ sơ 360°',
                                      adminUid: adminUid,
                                      adminEmail: adminEmail,
                                    );
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Đã cập nhật hạng cho ${user.email}: ${opt.label}',
                                      ),
                                      backgroundColor: const Color(0xFF16A34A),
                                    ),
                                  );
                                }
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 18),

            // Sổ địa chỉ nhận hàng
            const Text(
              'Sổ địa chỉ nhận hàng đã lưu',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            const SizedBox(height: 8),
            addressesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text(
                'Không tải được sổ địa chỉ: $e',
                style: const TextStyle(fontSize: 12, color: Colors.red),
              ),
              data: (List<SavedAddress> addrs) {
                if (addrs.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Text(
                      'Người dùng chưa lưu địa chỉ nào trong Sổ địa chỉ.',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final a in addrs)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.place_outlined, size: 18, color: AppColors.brand600),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '${a.receiverName} (${a.phone})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: a.isDefault
                                              ? const Color(0xFFDCFCE7)
                                              : const Color(0xFFE2E8F0),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          a.isDefault ? '${a.label} (Mặc định)' : a.label,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: a.isDefault
                                                ? const Color(0xFF15803D)
                                                : const Color(0xFF475569),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    a.fullAddress,
                                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),

            // Lịch sử đơn hàng
            Text(
              'Lịch sử đơn hàng (${stats.orders.length})',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            const SizedBox(height: 8),
            if (stats.orders.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Text(
                  'Tài khoản này chưa phát sinh đơn hàng nào.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
              )
            else
              for (final o in stats.orders.take(30))
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  o.shortCode,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.brand600,
                                    fontSize: 13.5,
                                  ),
                                ),
                                if (o.createdAt != null)
                                  Text(
                                    formatDateTime(o.createdAt!),
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                  ),
                                if (o.invoiceInfo?.required == true)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFF6FF),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'VAT',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.brand600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${o.firstItemName}${o.itemCount > 1 ? ' (+${o.itemCount - 1} món)' : ''} • ${o.paymentMethod.label}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatPrice(o.total),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${o.status.label} • ${o.paymentStatus.label}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: o.status == OrderStatus.canceled
                                  ? const Color(0xFFDC2626)
                                  : (o.status == OrderStatus.delivered ||
                                          o.status == OrderStatus.completed
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFFD97706)),
                            ),
                          ),
                        ],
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

class _MiniKpi extends StatelessWidget {
  const _MiniKpi({
    required this.width,
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}
