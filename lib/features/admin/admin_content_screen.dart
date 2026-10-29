// lib/features/admin/admin_content_screen.dart
// Màn hình Quản lý Tuyển dụng & Nội dung DHHShop (CMS) dành cho Admin:
// - Đăng bài tuyển dụng, sửa, xóa, bật/tắt trạng thái nhận hồ sơ
// - Quản lý nội dung trang giới thiệu & danh sách cam kết DHHShop
// Mọi thao tác đều được ghi nhận vào nhật ký kiểm toán audit_logs.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/career_item.dart';
import '../../models/store_settings.dart';
import '../../repositories/admin_repository.dart';
import 'admin_settings_screen.dart';

class AdminContentScreen extends ConsumerStatefulWidget {
  const AdminContentScreen({super.key});

  @override
  ConsumerState<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends ConsumerState<AdminContentScreen> {
  int _activeTab = 0; // 0: Tuyển dụng, 1: Giới thiệu & Cam kết

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Text(
                          'Quản lý Tuyển dụng & Nội dung',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Đăng tin tuyển dụng nhân viên, bật/tắt nhận hồ sơ và biên tập bài viết giới thiệu, cam kết, tùy chỉnh toàn bộ chân trang (Footer).',
                      style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Tab Switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                _TabButton(
                  title: 'Tin Tuyển Dụng',
                  icon: Icons.work_outline_rounded,
                  isSelected: _activeTab == 0,
                  onTap: () => setState(() => _activeTab = 0),
                ),
                _TabButton(
                  title: 'Giới thiệu & Chân trang (Footer)',
                  icon: Icons.article_outlined,
                  isSelected: _activeTab == 1,
                  onTap: () => setState(() => _activeTab = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Tab View
          if (_activeTab == 0)
            const _CareersManagementSection()
          else
            const _StoreContentSection(),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    const BoxShadow(
                      color: Colors.black12,
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    )
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? AppColors.brand600 : const Color(0xFF64748B),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SECTION 1: QUẢN LÝ TIN TUYỂN DỤNG (CAREERS)
// ═════════════════════════════════════════════════════════════════════════════

class _CareersManagementSection extends ConsumerStatefulWidget {
  const _CareersManagementSection();

  @override
  ConsumerState<_CareersManagementSection> createState() =>
      _CareersManagementSectionState();
}

class _CareersManagementSectionState
    extends ConsumerState<_CareersManagementSection> {
  String _filterStatus = 'all'; // all, active, paused

  void _showCareerDialog({CareerItem? existing}) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _CareerFormDialog(
        existing: existing,
        onSave: (title, pay, description, requirements, status) async {
          final currentUser = FirebaseAuth.instance.currentUser;
          final adminUid = currentUser?.uid ?? 'unknown_admin';
          final adminEmail = currentUser?.email ?? 'admin@dhhshop.vn';
          final repo = ref.read(adminRepositoryProvider);

          try {
            if (existing == null) {
              await repo.createCareer(
                title: title,
                pay: pay,
                description: description,
                requirements: requirements,
                status: status,
                adminUid: adminUid,
                adminEmail: adminEmail,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã đăng tin tuyển dụng: "$title"'),
                    backgroundColor: AppColors.ok,
                  ),
                );
              }
            } else {
              await repo.updateCareer(
                careerId: existing.id,
                title: title,
                pay: pay,
                description: description,
                requirements: requirements,
                status: status,
                adminUid: adminUid,
                adminEmail: adminEmail,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã cập nhật tin tuyển dụng: "$title"'),
                    backgroundColor: AppColors.ok,
                  ),
                );
              }
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Lỗi: $e'),
                  backgroundColor: AppColors.err,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _confirmDelete(CareerItem career) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.err),
            SizedBox(width: 8),
            Text('Xác nhận xóa bài đăng'),
          ],
        ),
        content: Text(
          'Bạn có chắc chắn muốn xóa bài tuyển dụng "${career.title}"?\n'
          'Thao tác này sẽ gỡ bài khỏi hệ thống và được ghi nhận vào nhật ký kiểm toán.',
          style: const TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.err,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final currentUser = FirebaseAuth.instance.currentUser;
              final adminUid = currentUser?.uid ?? 'unknown_admin';
              final adminEmail = currentUser?.email ?? 'admin@dhhshop.vn';

              try {
                await ref.read(adminRepositoryProvider).deleteCareer(
                      careerId: career.id,
                      title: career.title,
                      adminUid: adminUid,
                      adminEmail: adminEmail,
                    );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Đã xóa bài tuyển dụng "${career.title}"'),
                      backgroundColor: const Color(0xFF334155),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Lỗi xóa bài: $e'),
                      backgroundColor: AppColors.err,
                    ),
                  );
                }
              }
            },
            child: const Text('Xác nhận Xóa'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleRequirement(CareerItem career, int index) async {
    final reqs = List<String>.from(career.requirements);
    if (index < 0 || index >= reqs.length) return;
    final item = CareerRequirement.parse(reqs[index]);
    final toggled = item.toggle();
    reqs[index] = toggled.toRawString();

    final currentUser = FirebaseAuth.instance.currentUser;
    final adminUid = currentUser?.uid ?? 'unknown_admin';
    final adminEmail = currentUser?.email ?? 'admin@dhhshop.vn';

    try {
      await ref.read(adminRepositoryProvider).updateCareer(
            careerId: career.id,
            title: career.title,
            pay: career.pay,
            description: career.description,
            requirements: reqs,
            status: career.status,
            adminUid: adminUid,
            adminEmail: adminEmail,
            reason: 'Đổi tiêu chí: "${item.text}" -> ${toggled.isPositive ? "✓ Được làm / Nên có" : "✗ Không nên có / Tránh"}',
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              toggled.isPositive
                  ? 'Đã đổi "${item.text}" thành: ✓ Được làm / Nên có'
                  : 'Đã đổi "${item.text}" thành: ✗ Không nên có / Tránh',
            ),
            backgroundColor: toggled.isPositive ? AppColors.ok : AppColors.err,
            duration: const Duration(milliseconds: 1500),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi cập nhật: $e'),
            backgroundColor: AppColors.err,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final careersAsync = ref.watch(careersStreamProvider);

    return careersAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, st) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text('Lỗi tải danh sách tuyển dụng: $e',
              style: const TextStyle(color: AppColors.err)),
        ),
      ),
      data: (careers) {
        final totalCount = careers.length;
        final activeCount = careers.where((c) => c.isActive).length;
        final pausedCount = careers.where((c) => c.isPaused).length;

        final filteredCareers = careers.where((c) {
          if (_filterStatus == 'active') return c.isActive;
          if (_filterStatus == 'paused') return c.isPaused;
          return true;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top action bar & stats
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _StatBadge(
                          label: 'Tất cả',
                          count: totalCount,
                          isSelected: _filterStatus == 'all',
                          color: const Color(0xFF0F172A),
                          onTap: () => setState(() => _filterStatus = 'all'),
                        ),
                        _StatBadge(
                          label: 'Đang tuyển',
                          count: activeCount,
                          isSelected: _filterStatus == 'active',
                          color: AppColors.ok,
                          onTap: () => setState(() => _filterStatus = 'active'),
                        ),
                        _StatBadge(
                          label: 'Tạm dừng',
                          count: pausedCount,
                          isSelected: _filterStatus == 'paused',
                          color: const Color(0xFFD97706),
                          onTap: () => setState(() => _filterStatus = 'paused'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showCareerDialog(),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Đăng Tin Mới'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Empty state
            if (filteredCareers.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.work_off_outlined,
                        size: 48, color: Color(0xFF94A3B8)),
                    const SizedBox(height: 12),
                    Text(
                      _filterStatus == 'all'
                          ? 'Chưa có bài đăng tuyển dụng nào'
                          : 'Không có tin tuyển dụng nào theo bộ lọc đã chọn',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Bấm nút "Đăng Tin Mới" ở trên để tạo bài tuyển dụng đầu tiên.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              )
            else
              // Cards list
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredCareers.length,
                separatorBuilder: (ctx, i) => const SizedBox(height: 12),
                itemBuilder: (ctx, i) {
                  final career = filteredCareers[i];
                  return _CareerAdminCard(
                    career: career,
                    onEdit: () => _showCareerDialog(existing: career),
                    onDelete: () => _confirmDelete(career),
                    onToggleRequirement: (idx) =>
                        _toggleRequirement(career, idx),
                    onToggleStatus: (nextStatus) async {
                      final currentUser = FirebaseAuth.instance.currentUser;
                      final adminUid = currentUser?.uid ?? 'unknown_admin';
                      final adminEmail =
                          currentUser?.email ?? 'admin@dhhshop.vn';

                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await ref
                            .read(adminRepositoryProvider)
                            .toggleCareerStatus(
                              careerId: career.id,
                              title: career.title,
                              newStatus: nextStatus,
                              adminUid: adminUid,
                              adminEmail: adminEmail,
                            );
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              nextStatus == 'active'
                                  ? 'Đã mở nhận hồ sơ: "${career.title}"'
                                  : 'Đã tạm dừng nhận hồ sơ: "${career.title}"',
                            ),
                            backgroundColor: nextStatus == 'active'
                                ? AppColors.ok
                                : const Color(0xFFD97706),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Lỗi cập nhật: $e'),
                            backgroundColor: AppColors.err,
                          ),
                        );
                      }
                    },
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.12) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFCBD5E1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? color : const Color(0xFF475569),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? color : const Color(0xFF94A3B8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CareerAdminCard extends StatelessWidget {
  const _CareerAdminCard({
    required this.career,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleStatus,
    this.onToggleRequirement,
  });

  final CareerItem career;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<String> onToggleStatus;
  final void Function(int index)? onToggleRequirement;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: career.isActive ? const Color(0xFFE2E8F0) : const Color(0xFFF1F5F9),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Title, Pay, Status Badge, Actions
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          career.title,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: career.isActive
                                ? const Color(0xFF0F172A)
                                : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Text(
                            career.pay,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: career.isActive
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: career.isActive
                                  ? const Color(0xFFA7F3D0)
                                  : const Color(0xFFFDE68A),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: career.isActive
                                      ? AppColors.ok
                                      : const Color(0xFFD97706),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                career.isActive
                                    ? 'Đang tuyển dụng'
                                    : 'Tạm dừng nhận hồ sơ',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: career.isActive
                                      ? const Color(0xFF047857)
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (career.updatedAt != null) ...[
                          const SizedBox(width: 10),
                          Text(
                            'Cập nhật: ${formatDateTime(career.updatedAt!)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Status Toggle Switch
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    career.isActive ? 'Nhận hồ sơ' : 'Tạm dừng',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: career.isActive
                          ? AppColors.ok
                          : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Switch(
                    value: career.isActive,
                    activeThumbColor: AppColors.ok,
                    onChanged: (val) {
                      onToggleStatus(val ? 'active' : 'paused');
                    },
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined,
                        size: 20, color: Color(0xFF475569)),
                    tooltip: 'Chỉnh sửa tin',
                    onPressed: onEdit,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        size: 20, color: AppColors.err),
                    tooltip: 'Xóa bài đăng',
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Description
          if (career.description.isNotEmpty) ...[
            Text(
              career.description,
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF475569),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Requirements
          if (career.requirements.isNotEmpty) ...[
            const Row(
              children: [
                Text(
                  'YÊU CẦU ỨNG VIÊN:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  '(Bấm vào mục để đổi giữa ✓ Được làm và ✗ Không nên có)',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (var i = 0; i < career.requirements.length; i++) ...[
                  () {
                    final req = CareerRequirement.parse(career.requirements[i]);
                    final isPos = req.isPositive;
                    return Tooltip(
                      message: isPos
                          ? 'Đang là [✓ Được làm / Nên có] — Bấm để đổi sang [✗ Không nên có / Tránh]'
                          : 'Đang là [✗ Không nên có / Tránh] — Bấm để đổi sang [✓ Được làm / Nên có]',
                      child: InkWell(
                        onTap: () => onToggleRequirement?.call(i),
                        borderRadius: BorderRadius.circular(6),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isPos
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isPos
                                  ? const Color(0xFFA7F3D0)
                                  : const Color(0xFFFECACA),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isPos
                                    ? Icons.check_circle_rounded
                                    : Icons.cancel_rounded,
                                size: 15,
                                color: isPos ? AppColors.ok : AppColors.err,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                req.text,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: isPos
                                      ? const Color(0xFF065F46)
                                      : const Color(0xFF991B1B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }(),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// DIALOG: TẠO / SỬA TIN TUYỂN DỤNG
// ═════════════════════════════════════════════════════════════════════════════

class _CareerFormDialog extends StatefulWidget {
  const _CareerFormDialog({
    this.existing,
    required this.onSave,
  });

  final CareerItem? existing;
  final Future<void> Function(
    String title,
    String pay,
    String description,
    List<String> requirements,
    String status,
  ) onSave;

  @override
  State<_CareerFormDialog> createState() => _CareerFormDialogState();
}

class _CareerFormDialogState extends State<_CareerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _payCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _newReqCtrl;
  late final TextEditingController _bulkPasteCtrl;
  late List<CareerRequirement> _reqList;
  bool _newReqIsPositive = true;
  bool _showBulkPaste = false;
  late String _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _titleCtrl = TextEditingController(text: ex?.title ?? '');
    _payCtrl = TextEditingController(text: ex?.pay ?? '4 – 5 triệu/tháng');
    _descCtrl = TextEditingController(text: ex?.description ?? '');
    _newReqCtrl = TextEditingController();
    _bulkPasteCtrl = TextEditingController();
    _reqList = (ex?.requirements ?? []).map(CareerRequirement.parse).toList();
    _status = ex?.status ?? 'active';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _payCtrl.dispose();
    _descCtrl.dispose();
    _newReqCtrl.dispose();
    _bulkPasteCtrl.dispose();
    super.dispose();
  }

  void _addRequirement() {
    final text = _newReqCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _reqList.add(CareerRequirement(text: text, isPositive: _newReqIsPositive));
      _newReqCtrl.clear();
    });
  }

  void _importBulkPaste() {
    final text = _bulkPasteCtrl.text.trim();
    if (text.isEmpty) return;
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty);
    setState(() {
      for (final line in lines) {
        _reqList.add(CareerRequirement.parse(line));
      }
      _bulkPasteCtrl.clear();
      _showBulkPaste = false;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_newReqCtrl.text.trim().isNotEmpty) {
      _reqList.add(CareerRequirement(
        text: _newReqCtrl.text.trim(),
        isPositive: _newReqIsPositive,
      ));
      _newReqCtrl.clear();
    }

    final rawReqs = _reqList.map((r) => r.toRawString()).toList();

    setState(() => _saving = true);
    try {
      await widget.onSave(
        _titleCtrl.text.trim(),
        _payCtrl.text.trim(),
        _descCtrl.text.trim(),
        rawReqs,
        _status,
      );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;

    return AlertDialog(
      title: Row(
        children: [
          Icon(
            isNew ? Icons.add_circle_outline_rounded : Icons.edit_note_rounded,
            color: AppColors.brand600,
          ),
          const SizedBox(width: 8),
          Text(isNew ? 'Đăng Tin Tuyển Dụng Mới' : 'Chỉnh Sửa Tin Tuyển Dụng'),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Vị trí tuyển dụng
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Vị trí / Chức danh tuyển dụng *',
                    hintText: 'Ví dụ: Nhân viên bán hàng, Kỹ thuật viên IT',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Vui lòng nhập vị trí tuyển dụng';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // Mức lương
                TextFormField(
                  controller: _payCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Mức lương / Thu nhập *',
                    hintText: 'Ví dụ: 4 – 5 triệu/tháng, Thỏa thuận',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Vui lòng nhập mức lương';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // Trạng thái tuyển dụng
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      const Text(
                        'Trạng thái tiếp nhận:',
                        style: TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Đang tuyển'),
                            selected: _status == 'active',
                            selectedColor: const Color(0xFFD1FAE5),
                            labelStyle: TextStyle(
                              color: _status == 'active'
                                  ? const Color(0xFF065F46)
                                  : const Color(0xFF475569),
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (val) {
                              if (val) setState(() => _status = 'active');
                            },
                          ),
                          ChoiceChip(
                            label: const Text('Tạm dừng'),
                            selected: _status == 'paused',
                            selectedColor: const Color(0xFFFEF3C7),
                            labelStyle: TextStyle(
                              color: _status == 'paused'
                                  ? const Color(0xFF92400E)
                                  : const Color(0xFF475569),
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (val) {
                              if (val) setState(() => _status = 'paused');
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Mô tả công việc
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả công việc',
                    hintText:
                        'Tư vấn khách tại quầy, gói hàng, hướng dẫn kiểm tra tem bảo hành...',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 14),

                // Khu vực Yêu cầu ứng viên (Interactive list with ✓ / ✗ toggle)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Yêu cầu ứng viên (Bấm ✓ hoặc ✗ để đổi):',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () =>
                                setState(() => _showBulkPaste = !_showBulkPaste),
                            icon: Icon(
                                _showBulkPaste
                                    ? Icons.close
                                    : Icons.playlist_add,
                                size: 16),
                            label: Text(
                                _showBulkPaste
                                    ? 'Đóng'
                                    : 'Dán nhiều dòng',
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      if (_showBulkPaste) ...[
                        TextFormField(
                          controller: _bulkPasteCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText:
                                'Dán nhiều dòng (Mỗi dòng một tiêu chí; có "!" hoặc "[x]" tự thành ✗ Đỏ)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                            ),
                            onPressed: _importBulkPaste,
                            child: const Text('Thêm các dòng này',
                                style: TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Ô nhập yêu cầu mới + chọn kiểu ✓ hoặc ✗
                      Row(
                        children: [
                          // Nút chuyển đổi loại tiêu chí trước khi thêm
                          InkWell(
                            onTap: () => setState(
                                () => _newReqIsPositive = !_newReqIsPositive),
                            borderRadius: BorderRadius.circular(8),
                            child: Tooltip(
                              message: _newReqIsPositive
                                  ? 'Đang chọn: ✓ Được làm / Nên có (Bấm để đổi thành ✗ Không nên có)'
                                  : 'Đang chọn: ✗ Không nên có / Tránh (Bấm để đổi thành ✓ Được làm)',
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 10),
                                decoration: BoxDecoration(
                                  color: _newReqIsPositive
                                      ? const Color(0xFFECFDF5)
                                      : const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _newReqIsPositive
                                        ? const Color(0xFFA7F3D0)
                                        : const Color(0xFFFECACA),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _newReqIsPositive
                                          ? Icons.check_circle_rounded
                                          : Icons.cancel_rounded,
                                      size: 16,
                                      color: _newReqIsPositive
                                          ? AppColors.ok
                                          : AppColors.err,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _newReqIsPositive ? '✓ Nên có' : '✗ Tránh',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _newReqIsPositive
                                            ? const Color(0xFF065F46)
                                            : const Color(0xFF991B1B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _newReqCtrl,
                              decoration: InputDecoration(
                                hintText: _newReqIsPositive
                                    ? 'Ví dụ: Có xe máy, Biết dùng vi tính...'
                                    : 'Ví dụ: Không được ngồi nhìn, Tránh đi muộn...',
                                border: const OutlineInputBorder(),
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
                              ),
                              onFieldSubmitted: (_) => _addRequirement(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.brand600,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: _addRequirement,
                            child: const Text('Thêm'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Danh sách các yêu cầu hiện tại
                      if (_reqList.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Chưa có yêu cầu nào. Nhập vào ô trên và bấm "Thêm".',
                            style: TextStyle(
                                fontSize: 12.5, color: Color(0xFF94A3B8)),
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < _reqList.length; i++) ...[
                              () {
                                final r = _reqList[i];
                                return Container(
                                  padding:
                                      const EdgeInsets.fromLTRB(8, 4, 4, 4),
                                  decoration: BoxDecoration(
                                    color: r.isPositive
                                        ? const Color(0xFFECFDF5)
                                        : const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: r.isPositive
                                          ? const Color(0xFFA7F3D0)
                                          : const Color(0xFFFECACA),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InkWell(
                                        onTap: () {
                                          setState(() {
                                            _reqList[i] = r.toggle();
                                          });
                                        },
                                        child: Tooltip(
                                          message: r.isPositive
                                              ? 'Đang là [✓ Được làm / Nên có] — Bấm để đổi sang [✗ Không nên có / Tránh]'
                                              : 'Đang là [✗ Không nên có / Tránh] — Bấm để đổi sang [✓ Được làm / Nên có]',
                                          child: Icon(
                                            r.isPositive
                                                ? Icons.check_circle_rounded
                                                : Icons.cancel_rounded,
                                            size: 16,
                                            color: r.isPositive
                                                ? AppColors.ok
                                                : AppColors.err,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      InkWell(
                                        onTap: () {
                                          setState(() {
                                            _reqList[i] = r.toggle();
                                          });
                                        },
                                        child: Text(
                                          r.text,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: r.isPositive
                                                ? const Color(0xFF065F46)
                                                : const Color(0xFF991B1B),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        iconSize: 16,
                                        icon: const Icon(Icons.close_rounded,
                                            color: Color(0xFF94A3B8)),
                                        tooltip: 'Xóa yêu cầu này',
                                        onPressed: () {
                                          setState(() {
                                            _reqList.removeAt(i);
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              }(),
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.brand600,
            foregroundColor: Colors.white,
          ),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Text(isNew ? 'Đăng Bài' : 'Lưu Thay Đổi'),
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SECTION 2: BIÊN TẬP NỘI DUNG GIỚI THIỆU & CAM KẾT (ABOUT CMS)
// ═════════════════════════════════════════════════════════════════════════════

class _StoreContentSection extends ConsumerStatefulWidget {
  const _StoreContentSection();

  @override
  ConsumerState<_StoreContentSection> createState() =>
      _StoreContentSectionState();
}

class _StoreContentSectionState extends ConsumerState<_StoreContentSection> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _hoursCtrl;
  late final TextEditingController _introCtrl;
  late final TextEditingController _commitmentsCtrl;
  late final TextEditingController _footerDescCtrl;
  late final TextEditingController _footerBadgeCtrl;
  late final TextEditingController _mapNoteCtrl;
  late final TextEditingController _copyrightCtrl;
  bool _showMap = true;
  bool _initialized = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _addressCtrl = TextEditingController();
    _hoursCtrl = TextEditingController();
    _introCtrl = TextEditingController();
    _commitmentsCtrl = TextEditingController();
    _footerDescCtrl = TextEditingController();
    _footerBadgeCtrl = TextEditingController();
    _mapNoteCtrl = TextEditingController();
    _copyrightCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _hoursCtrl.dispose();
    _introCtrl.dispose();
    _commitmentsCtrl.dispose();
    _footerDescCtrl.dispose();
    _footerBadgeCtrl.dispose();
    _mapNoteCtrl.dispose();
    _copyrightCtrl.dispose();
    super.dispose();
  }

  void _populate(StoreSettings settings) {
    if (_initialized) return;
    _nameCtrl.text = settings.name.isNotEmpty ? settings.name : 'DHHShop';
    _phoneCtrl.text = settings.phone.isNotEmpty ? settings.phone : '088 697 6868';
    _addressCtrl.text = settings.address.isNotEmpty
        ? settings.address
        : '83–85 Thái Hà, Trung Liệt, Đống Đa, Hà Nội';
    _hoursCtrl.text = settings.openingHours.isNotEmpty
        ? settings.openingHours
        : '08:00 – 20:00 (Hằng ngày)';
    _introCtrl.text = settings.aboutIntro.isNotEmpty
        ? settings.aboutIntro
        : 'DHHShop là cửa hàng điện tử gia đình tại 83–85 Thái Hà, Đống Đa, Hà Nội. '
            'Chúng tôi bán trực tiếp, không qua trung gian, nên giá và tồn kho luôn là số thật.';

    if (settings.commitments.isNotEmpty) {
      _commitmentsCtrl.text = settings.commitments.join('\n');
    } else {
      _commitmentsCtrl.text =
          'Hàng chính hãng, có tem bảo hành — kiểm tra tem trước khi nhận\n'
          'Giá và số tồn hiển thị đúng kho, cập nhật ngay khi có người đặt\n'
          'Báo giá rõ ràng trước khi thanh toán, không phí ẩn phát sinh\n'
          'Đổi trả trong 7 ngày nếu hàng lỗi, không cần lý do đặc biệt';
    }

    _footerDescCtrl.text = settings.footerDescription;
    _footerBadgeCtrl.text = settings.footerBadge;
    _showMap = settings.showMap;
    _mapNoteCtrl.text = settings.mapNote;
    _copyrightCtrl.text = settings.copyright.isNotEmpty
        ? settings.copyright
        : '© 2026 ${settings.name.isNotEmpty ? settings.name : 'DHHShop'}';

    _initialized = true;
  }

  Future<void> _save(StoreSettings currentSettings) async {
    if (!_formKey.currentState!.validate()) return;

    final commitments = _commitmentsCtrl.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    setState(() => _saving = true);
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final adminUid = currentUser?.uid ?? 'unknown_admin';
      final adminEmail = currentUser?.email ?? 'admin@dhhshop.vn';

      await ref.read(adminRepositoryProvider).updateStoreSettings(
            name: _nameCtrl.text.trim(),
            phone: _phoneCtrl.text.trim(),
            address: _addressCtrl.text.trim(),
            openingHours: _hoursCtrl.text.trim(),
            deliveryFeeFlat: currentSettings.deliveryFeeFlat,
            bankBin: currentSettings.bankBin,
            bankAccountNo: currentSettings.bankAccountNo,
            bankAccountName: currentSettings.bankAccountName,
            aboutIntro: _introCtrl.text.trim(),
            commitments: commitments,
            footerDescription: _footerDescCtrl.text.trim(),
            footerBadge: _footerBadgeCtrl.text.trim(),
            showMap: _showMap,
            mapNote: _mapNoteCtrl.text.trim(),
            copyright: _copyrightCtrl.text.trim(),
            adminUid: adminUid,
            adminEmail: adminEmail,
            reason: 'Admin cập nhật thông tin cửa hàng & cấu hình Footer',
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã lưu thông tin cửa hàng & cấu hình Footer thành công!'),
            backgroundColor: AppColors.ok,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi cập nhật: $e'),
            backgroundColor: AppColors.err,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(adminSettingsStreamProvider);

    return settingsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, st) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text('Lỗi tải cấu hình: $e',
              style: const TextStyle(color: AppColors.err)),
        ),
      ),
      data: (settings) {
        _populate(settings);

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.storefront_rounded, color: AppColors.brand600),
                    SizedBox(width: 8),
                    Text(
                      'Biên tập thông tin Giới thiệu & Cam kết hiển thị cho khách',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Nội dung tại đây sẽ được đồng bộ ngay lập tức lên trang Giới thiệu (/info/about) và chân trang (Footer) của toàn bộ khách hàng trên Web và Mobile.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 20),

                // Tên cửa hàng & Hotline
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Tên cửa hàng *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.business_outlined),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Vui lòng nhập tên cửa hàng'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _phoneCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Hotline tiếp nhận & tư vấn',
                          hintText: 'Ví dụ: 088 697 6868',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.phone_outlined),
                          helperText: 'Để trống nếu muốn ẩn số hotline ở Footer.',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Địa chỉ & Giờ làm việc
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Địa chỉ cửa hàng',
                          hintText: 'Ví dụ: 83–85 Thái Hà, Đống Đa, Hà Nội',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.place_outlined),
                          helperText: 'Để trống nếu muốn ẩn địa chỉ ở Footer.',
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _hoursCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Giờ mở cửa / làm việc',
                          hintText: 'Ví dụ: 08:00 – 20:00 (Hằng ngày)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.schedule_outlined),
                          helperText: 'Để trống nếu muốn ẩn giờ làm việc ở Footer.',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Dẫn nhập giới thiệu
                TextFormField(
                  controller: _introCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Dẫn nhập giới thiệu DHHShop (Intro Lead)',
                    hintText:
                        'DHHShop là cửa hàng điện tử gia đình tại 83–85 Thái Hà...',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),

                // Danh sách cam kết
                TextFormField(
                  controller: _commitmentsCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText:
                        'Danh sách Cam kết của DHHShop (Mỗi dòng một cam kết)',
                    hintText:
                        'Hàng chính hãng, có tem bảo hành\nGiá và số tồn hiển thị đúng kho\nĐổi trả trong 7 ngày nếu lỗi',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                const SizedBox(height: 24),

                // SECTION: CẤU HÌNH & TÙY CHỈNH CHÂN TRANG (FOOTER)
                const Row(
                  children: [
                    Icon(Icons.dashboard_customize_outlined, color: AppColors.brand600),
                    SizedBox(width: 8),
                    Text(
                      'Tùy chỉnh thông tin Chân trang (Footer)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Quản trị viên có toàn quyền chỉnh sửa hoặc để trống để ẩn bất kỳ dòng thông tin nào ở Footer trên toàn trang web.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),

                // Mô tả ngắn chân trang (Cột 1)
                TextFormField(
                  controller: _footerDescCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả ngắn chân trang (Cột 1 - Dưới logo)',
                    hintText: 'Ví dụ: Cửa hàng điện tử gia đình, phân phối chính hãng.',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                    helperText: 'Hiển thị dưới logo DHHShop tại chân trang. Có thể xoá trống nếu không muốn hiện.',
                  ),
                ),
                const SizedBox(height: 16),

                // Dòng cam kết chân trang (Cột 4)
                TextFormField(
                  controller: _footerBadgeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Dòng cam kết chân trang (Cột 4 - Thông tin cửa hàng)',
                    hintText: 'Ví dụ: 🛡 Hàng chính hãng · tem bảo hành',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.verified_outlined),
                    helperText: 'Dòng cam kết ở cột Thông tin cửa hàng. Xoá trống để ẩn dòng này.',
                  ),
                ),
                const SizedBox(height: 16),

                // Khung Bản đồ chân trang
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Hiển thị ô vị trí/bản đồ cửa hàng ở Footer',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        subtitle: const Text(
                          'Bật để hiển thị khung sơ đồ vị trí cửa hàng tại cột Thông tin cửa hàng.',
                          style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                        ),
                        value: _showMap,
                        activeThumbColor: AppColors.ok,
                        onChanged: (val) => setState(() => _showMap = val),
                      ),
                      if (_showMap) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _mapNoteCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Ghi chú dưới khung bản đồ',
                            hintText: 'Ví dụ: Bản đồ sẽ được cập nhật.',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.map_outlined),
                            isDense: true,
                            helperText: 'Để trống nếu không muốn hiển thị dòng chú thích này.',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Dòng bản quyền chân trang
                TextFormField(
                  controller: _copyrightCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Dòng bản quyền chân trang (Thanh đáy Copyright)',
                    hintText: 'Ví dụ: © 2026 DHHShop',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.copyright_rounded),
                    helperText: 'Hiển thị ở thanh xám đáy cùng trang web. Mặc định: © 2026 DHHShop.',
                  ),
                ),
                const SizedBox(height: 24),

                // Save button
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _saving ? null : () => _save(settings),
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.save_rounded, size: 20),
                    label: Text(_saving
                        ? 'Đang lưu nội dung...'
                        : 'Lưu Cập Nhật Nội Dung'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
