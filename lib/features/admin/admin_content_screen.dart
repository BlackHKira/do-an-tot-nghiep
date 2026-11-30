// lib/features/admin/admin_content_screen.dart
// Màn hình Quản lý Tuyển dụng & Nội dung DHHShop (CMS) theo Stitch Screen 19 UC-25.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/career_item.dart';
import '../../models/store_settings.dart';
import '../../repositories/admin_repository.dart';
import 'admin_settings_screen.dart';
import 'widgets/admin_ui_helpers.dart';
part 'admin_content_screen_dialogs.dart';
part 'admin_content_screen_tabs.dart';


class AdminContentScreen extends ConsumerStatefulWidget {
  const AdminContentScreen({super.key});

  @override
  ConsumerState<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends ConsumerState<AdminContentScreen> {
  int _activeTab = 0;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 640;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(
        padding: EdgeInsets.all(isMobile ? 14 : 24),
        children: [
          const AdminPageHeader(
            breadcrumbs: [
              'HỆ THỐNG QUẢN TRỊ',
              'PHÂN HỆ ADMIN (UC-25)',
              'CMS TUYỂN DỤNG & FOOTER',
            ],
            title: 'Quản lý Tuyển dụng & Nội dung',
            subtitle:
                'Đăng tin tuyển dụng nhân viên, bật/tắt nhận hồ sơ và biên tập bài viết giới thiệu, cam kết cùng xem trước trực tiếp chân trang (Footer).',
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                AppTabButton(
                  title: 'Tin Tuyển Dụng',
                  icon: Icons.work_outline_rounded,
                  isSelected: _activeTab == 0,
                  activeIconColor: AppColors.navyPrimary,
                  onTap: () => setState(() => _activeTab = 0),
                ),
                AppTabButton(
                  title: isMobile
                      ? 'Giới thiệu & Footer'
                      : 'Giới thiệu & Chân trang (Footer)',
                  icon: Icons.article_outlined,
                  isSelected: _activeTab == 1,
                  activeIconColor: AppColors.navyPrimary,
                  onTap: () => setState(() => _activeTab = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_activeTab == 0)
            const _CareersManagementSection()
          else
            const _StoreContentSection(),
        ],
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
  String _filterStatus = 'all';

  void _showCareerDialog({CareerItem? existing}) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CareerFormDialog(
        existing: existing,
        onSave: (title, pay, description, requirements, status) async {
          final repo = ref.read(adminRepositoryProvider);
          await runAdminActorAction<void>(
            ref: ref,
            context: context,
            successMessage: existing == null
                ? 'Đã đăng tin tuyển dụng: "$title"'
                : 'Đã cập nhật tin tuyển dụng: "$title"',
            action: (uid, email) => existing == null
                ? repo.createCareer(
                    title: title,
                    pay: pay,
                    description: description,
                    requirements: requirements,
                    status: status,
                    adminUid: uid,
                    adminEmail: email,
                  )
                : repo.updateCareer(
                    careerId: existing.id,
                    title: title,
                    pay: pay,
                    description: description,
                    requirements: requirements,
                    status: status,
                    adminUid: uid,
                    adminEmail: email,
                  ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(CareerItem career) async {
    final confirmed = await AppFeedback.confirmDialog(
      context,
      title: 'Xác nhận xóa bài đăng',
      icon: Icons.warning_amber_rounded,
      confirmLabel: 'Xác nhận Xóa',
      cancelLabel: 'Hủy',
      isDestructive: true,
      message:
          'Bạn có chắc chắn muốn xóa bài tuyển dụng "${career.title}"?\n'
          'Thao tác này sẽ gỡ bài khỏi hệ thống và được ghi nhận vào nhật ký kiểm toán.',
    );
    if (!confirmed || !mounted) return;
    await runAdminActorAction<void>(
      ref: ref,
      context: context,
      errorPrefix: 'Lỗi xóa bài',
      successMessage: 'Đã xóa bài tuyển dụng "${career.title}"',
      successColor: AppColors.inverseSurface,
      action: (uid, email) => ref.read(adminRepositoryProvider).deleteCareer(
            careerId: career.id,
            title: career.title,
            adminUid: uid,
            adminEmail: email,
          ),
    );
  }

  Future<void> _toggleRequirement(CareerItem career, int index) async {
    final reqs = List<String>.from(career.requirements);
    if (index < 0 || index >= reqs.length) return;
    final item = CareerRequirement.parse(reqs[index]);
    final toggled = item.toggle();
    reqs[index] = toggled.toRawString();
    try {
      final (uid, email) = await AdminRepository.readAdminActorFromRef(ref);
      await ref.read(adminRepositoryProvider).updateCareer(
            careerId: career.id,
            title: career.title,
            pay: career.pay,
            description: career.description,
            requirements: reqs,
            status: career.status,
            adminUid: uid,
            adminEmail: email,
            reason:
                'Đổi tiêu chí: "${item.text}" -> ${toggled.isPositive ? "✓ Được làm / Nên có" : "✗ Không nên có / Tránh"}',
          );
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          toggled.isPositive
              ? 'Đã đổi "${item.text}" thành: ✓ Được làm / Nên có'
              : 'Đã đổi "${item.text}" thành: ✗ Không nên có / Tránh',
          backgroundColor:
              toggled.isPositive ? AppColors.emerald : AppColors.crimson,
          duration: const Duration(milliseconds: 1500),
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi cập nhật: $e', isError: true);
      }
    }
  }

  Future<void> _toggleStatus(CareerItem career, String nextStatus) async {
    await runAdminActorAction<void>(
      ref: ref,
      context: context,
      errorPrefix: 'Lỗi cập nhật',
      successMessage: nextStatus == 'active'
          ? 'Đã mở nhận hồ sơ: "${career.title}"'
          : 'Đã tạm dừng nhận hồ sơ: "${career.title}"',
      successColor:
          nextStatus == 'active' ? AppColors.emerald : AppColors.amberWarn,
      action: (uid, email) =>
          ref.read(adminRepositoryProvider).toggleCareerStatus(
                careerId: career.id,
                title: career.title,
                newStatus: nextStatus,
                adminUid: uid,
                adminEmail: email,
              ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final careersAsync = ref.watch(careersStreamProvider);
    return careersAsync.when(
      loading: () => const AppLoadingState(),
      error: (e, _) =>
          AppErrorState(message: 'Lỗi tải danh sách tuyển dụng: $e'),
      data: (careers) {
        final activeCount = careers.where((c) => c.isActive).length;
        final pausedCount = careers.where((c) => c.isPaused).length;
        final filtered = careers.where((c) {
          if (_filterStatus == 'active') return c.isActive;
          if (_filterStatus == 'paused') return c.isPaused;
          return true;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: adminCardDecoration(radius: 14),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (key, label, count, color) in [
                        ('all', 'Tất cả', careers.length, null),
                        ('active', 'Đang tuyển', activeCount, AppColors.emerald),
                        ('paused', 'Tạm dừng', pausedCount, AppColors.amberWarn),
                      ])
                        AppFilterChip(
                          label: label,
                          count: count,
                          isSelected: _filterStatus == key,
                          selectedColor: color,
                          onTap: () => setState(() => _filterStatus = key),
                        ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showCareerDialog(),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text(
                      'Đăng Tin Mới',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: adminPrimaryButtonStyle(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              AppEmptyState(
                icon: Icons.work_off_outlined,
                title: _filterStatus == 'all'
                    ? 'Chưa có bài đăng tuyển dụng nào'
                    : 'Không có tin tuyển dụng nào theo bộ lọc đã chọn',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final career = filtered[i];
                  return _CareerAdminCard(
                    career: career,
                    onEdit: () => _showCareerDialog(existing: career),
                    onDelete: () => _confirmDelete(career),
                    onToggleRequirement: (idx) =>
                        _toggleRequirement(career, idx),
                    onToggleStatus: (next) => _toggleStatus(career, next),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _CareerReqChip extends StatelessWidget {
  const _CareerReqChip({
    required this.req,
    required this.onToggle,
    this.onDelete,
  });

  final CareerRequirement req;
  final VoidCallback onToggle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final isPos = req.isPositive;
    final tooltip = isPos
        ? 'Đang là [✓ Được làm / Nên có] — Bấm để đổi sang [✗ Không nên có / Tránh]'
        : 'Đang là [✗ Không nên có / Tránh] — Bấm để đổi sang [✓ Được làm / Nên có]';
    final fg = isPos ? AppColors.emerald : AppColors.crimson;
    final bg = isPos ? AppColors.emeraldBg : AppColors.crimsonBg;
    final border = isPos
        ? AppColors.emerald.withValues(alpha: 0.25)
        : AppColors.crimson.withValues(alpha: 0.25);

    final labelRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isPos ? Icons.check_circle_rounded : Icons.cancel_rounded,
          size: onDelete == null ? 15 : 16,
          color: fg,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            req.text,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ),
      ],
    );

    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: onDelete == null
          ? const EdgeInsets.symmetric(horizontal: 10, vertical: 5)
          : const EdgeInsets.fromLTRB(8, 4, 4, 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: onDelete == null
          ? labelRow
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Tooltip(
                  message: tooltip,
                  child: InkWell(onTap: onToggle, child: labelRow),
                ),
                const SizedBox(width: 4),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  iconSize: 16,
                  icon: const Icon(Icons.close_rounded, color: AppColors.outline),
                  tooltip: 'Xóa yêu cầu này',
                  onPressed: onDelete,
                ),
              ],
            ),
    );

    if (onDelete != null) return box;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(8),
        child: box,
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
    final isMobile = MediaQuery.of(context).size.width < 600;
    final activeColor =
        career.isActive ? AppColors.emerald : AppColors.amberWarn;

    final titleAndMeta = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              career.title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: career.isActive
                    ? AppColors.onSurface
                    : AppColors.onSurfaceVariant,
              ),
            ),
            adminPillBadge(
              career.pay,
              fg: AppColors.navyPrimary,
              bg: AppColors.surfaceLow,
              borderColor: AppColors.primaryFixed,
              fontSize: 12,
              radius: 999,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: career.isActive
                    ? AppColors.emeraldBg
                    : AppColors.amberBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: activeColor.withValues(alpha: 0.25),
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
                      color: activeColor,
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
                      color: activeColor,
                    ),
                  ),
                ],
              ),
            ),
            if (career.updatedAt != null)
              Text(
                'Cập nhật: ${formatDateTime(career.updatedAt!)}',
                style: const TextStyle(fontSize: 12, color: AppColors.outline),
              ),
          ],
        ),
      ],
    );

    final actionControls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          career.isActive ? 'Nhận hồ sơ' : 'Tạm dừng',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: career.isActive
                ? AppColors.emerald
                : AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 4),
        Switch(
          value: career.isActive,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.navyPrimary,
          onChanged: (val) => onToggleStatus(val ? 'active' : 'paused'),
        ),
        const SizedBox(width: 4),
        IconButton(
          icon: const Icon(
            Icons.edit_outlined,
            size: 20,
            color: AppColors.navyPrimary,
          ),
          tooltip: 'Chỉnh sửa tin',
          onPressed: onEdit,
        ),
        IconButton(
          icon: const Icon(
            Icons.delete_outline_rounded,
            size: 20,
            color: AppColors.crimson,
          ),
          tooltip: 'Xóa bài đăng',
          onPressed: onDelete,
        ),
      ],
    );

    return AdminLeftAccentCard(
      accentColor: career.isActive ? AppColors.navyPrimary : AppColors.amberWarn,
      accentWidth: 3,
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            titleAndMeta,
            const SizedBox(height: 8),
            const Divider(height: 1, color: AppColors.surfaceContainer),
            const SizedBox(height: 4),
            Align(alignment: Alignment.centerRight, child: actionControls),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: titleAndMeta),
                const SizedBox(width: 12),
                actionControls,
              ],
            ),
          const SizedBox(height: 12),
          if (career.description.isNotEmpty) ...[
            Text(
              career.description,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (career.requirements.isNotEmpty) ...[
            const Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'YÊU CẦU ỨNG VIÊN:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.outline,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  '(Bấm vào mục để đổi giữa ✓ Được làm và ✗ Không nên có)',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: AppColors.outline,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (var i = 0; i < career.requirements.length; i++)
                  _CareerReqChip(
                    req: CareerRequirement.parse(career.requirements[i]),
                    onToggle: () => onToggleRequirement?.call(i),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

