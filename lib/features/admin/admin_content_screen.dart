// lib/features/admin/admin_content_screen.dart
// Màn hình Quản lý Tuyển dụng & Nội dung DHHShop (CMS) dành cho Admin.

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
      backgroundColor: const Color(0xFFF8FAFC),
      body: ListView(
        padding: EdgeInsets.all(isMobile ? 14 : 24),
        children: [
          Text(
            'Quản lý Tuyển dụng & Nội dung',
            style: TextStyle(
              fontSize: isMobile ? 20 : 24,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Đăng tin tuyển dụng nhân viên, bật/tắt nhận hồ sơ và biên tập bài viết giới thiệu, cam kết, tùy chỉnh toàn bộ chân trang (Footer).',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                AppTabButton(
                  title: 'Tin Tuyển Dụng',
                  icon: Icons.work_outline_rounded,
                  isSelected: _activeTab == 0,
                  activeIconColor: AppColors.brand600,
                  onTap: () => setState(() => _activeTab = 0),
                ),
                AppTabButton(
                  title: isMobile
                      ? 'Giới thiệu & Footer'
                      : 'Giới thiệu & Chân trang (Footer)',
                  icon: Icons.article_outlined,
                  isSelected: _activeTab == 1,
                  activeIconColor: AppColors.brand600,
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
      successColor: const Color(0xFF334155),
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
          backgroundColor: toggled.isPositive ? AppColors.ok : AppColors.err,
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
          nextStatus == 'active' ? AppColors.ok : const Color(0xFFD97706),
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
      error: (e, _) => AppErrorState(message: 'Lỗi tải danh sách tuyển dụng: $e'),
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
              decoration: adminCardDecoration(radius: 12),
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
                        ('all', 'Tất cả', careers.length, AppColors.ink1),
                        ('active', 'Đang tuyển', activeCount, AppColors.ok),
                        ('paused', 'Tạm dừng', pausedCount, const Color(0xFFD97706)),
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
                    onToggleRequirement: (idx) => _toggleRequirement(career, idx),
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
    final fg = isPos ? const Color(0xFF065F46) : const Color(0xFF991B1B);
    final bg = isPos ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2);
    final border = isPos ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA);

    final labelRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isPos ? Icons.check_circle_rounded : Icons.cancel_rounded,
          size: onDelete == null ? 15 : 16,
          color: isPos ? AppColors.ok : AppColors.err,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            req.text,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: fg),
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
        borderRadius: BorderRadius.circular(6),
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
                  icon: const Icon(Icons.close_rounded, color: AppColors.ink4),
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
        borderRadius: BorderRadius.circular(6),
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
    final activeColor = career.isActive ? AppColors.ok : const Color(0xFFD97706);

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
                fontWeight: FontWeight.w700,
                color: career.isActive ? AppColors.ink1 : AppColors.ink3,
              ),
            ),
            adminPillBadge(
              career.pay,
              fg: AppColors.brand600,
              bg: AppColors.brand50,
              borderColor: AppColors.brand200,
              fontSize: 12,
              radius: 12,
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
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                    decoration: BoxDecoration(shape: BoxShape.circle, color: activeColor),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    career.isActive ? 'Đang tuyển dụng' : 'Tạm dừng nhận hồ sơ',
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
            if (career.updatedAt != null)
              Text(
                'Cập nhật: ${formatDateTime(career.updatedAt!)}',
                style: const TextStyle(fontSize: 12, color: AppColors.ink4),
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
            fontWeight: FontWeight.w600,
            color: career.isActive ? AppColors.ok : AppColors.ink3,
          ),
        ),
        const SizedBox(width: 4),
        Switch(
          value: career.isActive,
          activeThumbColor: AppColors.ok,
          onChanged: (val) => onToggleStatus(val ? 'active' : 'paused'),
        ),
        const SizedBox(width: 4),
        IconButton(
          icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF475569)),
          tooltip: 'Chỉnh sửa tin',
          onPressed: onEdit,
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.err),
          tooltip: 'Xóa bài đăng',
          onPressed: onDelete,
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: adminCardDecoration(
        radius: 12,
        borderColor: career.isActive ? AppColors.line : const Color(0xFFF1F5F9),
        shadow: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            titleAndMeta,
            const SizedBox(height: 8),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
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
                color: Color(0xFF475569),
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
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink4,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  '(Bấm vào mục để đổi giữa ✓ Được làm và ✗ Không nên có)',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: AppColors.ink4,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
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

// ═════════════════════════════════════════════════════════════════════════════
// DIALOG: TẠO / SỬA TIN TUYỂN DỤNG
// ═════════════════════════════════════════════════════════════════════════════

class _CareerFormDialog extends StatefulWidget {
  const _CareerFormDialog({this.existing, required this.onSave});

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
    for (final c in [
      _titleCtrl,
      _payCtrl,
      _descCtrl,
      _newReqCtrl,
      _bulkPasteCtrl,
    ]) {
      c.dispose();
    }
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
    setState(() {
      for (final line
          in text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty)) {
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
    setState(() => _saving = true);
    try {
      await widget.onSave(
        _titleCtrl.text.trim(),
        _payCtrl.text.trim(),
        _descCtrl.text.trim(),
        _reqList.map((r) => r.toRawString()).toList(),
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
      insetPadding: adminDialogInsetPadding(context),
      title: adminDialogTitle(
        isNew ? Icons.add_circle_outline_rounded : Icons.edit_note_rounded,
        AppColors.brand600,
        isNew ? 'Đăng Tin Tuyển Dụng Mới' : 'Chỉnh Sửa Tin Tuyển Dụng',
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
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Vị trí / Chức danh tuyển dụng *',
                    hintText: 'Ví dụ: Nhân viên bán hàng, Kỹ thuật viên IT',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Vui lòng nhập vị trí tuyển dụng'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _payCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Mức lương / Thu nhập *',
                    hintText: 'Ví dụ: 4 – 5 triệu/tháng, Thỏa thuận',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Vui lòng nhập mức lương'
                      : null,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: adminCardDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderColor: AppColors.line2,
                    radius: 8,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      const Text('Trạng thái tiếp nhận:',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final (key, label, selBg, selFg) in [
                            ('active', 'Đang tuyển', const Color(0xFFD1FAE5), const Color(0xFF065F46)),
                            ('paused', 'Tạm dừng', const Color(0xFFFEF3C7), const Color(0xFF92400E)),
                          ])
                            ChoiceChip(
                              label: Text(label),
                              selected: _status == key,
                              selectedColor: selBg,
                              labelStyle: TextStyle(
                                color: _status == key ? selFg : const Color(0xFF475569),
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (val) {
                                if (val) setState(() => _status = key);
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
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
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: adminCardDecoration(
                    color: const Color(0xFFF8FAFC),
                    radius: 8,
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
                              _showBulkPaste ? Icons.close : Icons.playlist_add,
                              size: 16,
                            ),
                            label: Text(
                              _showBulkPaste ? 'Đóng' : 'Dán nhiều dòng',
                              style: const TextStyle(fontSize: 12),
                            ),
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
                      Row(
                        children: [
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
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: _addRequirement,
                            child: const Text('Thêm'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_reqList.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Chưa có yêu cầu nào. Nhập vào ô trên và bấm "Thêm".',
                            style: TextStyle(fontSize: 12.5, color: AppColors.ink4),
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < _reqList.length; i++)
                              _CareerReqChip(
                                req: _reqList[i],
                                onToggle: () => setState(
                                    () => _reqList[i] = _reqList[i].toggle()),
                                onDelete: () =>
                                    setState(() => _reqList.removeAt(i)),
                              ),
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
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController();
  final _introCtrl = TextEditingController();
  final _commitmentsCtrl = TextEditingController();
  final _footerDescCtrl = TextEditingController();
  final _footerBadgeCtrl = TextEditingController();
  final _mapNoteCtrl = TextEditingController();
  final _copyrightCtrl = TextEditingController();
  bool _showMap = true;
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _phoneCtrl,
      _addressCtrl,
      _hoursCtrl,
      _introCtrl,
      _commitmentsCtrl,
      _footerDescCtrl,
      _footerBadgeCtrl,
      _mapNoteCtrl,
      _copyrightCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _populate(StoreSettings s) {
    if (_initialized) return;
    _nameCtrl.text = s.name.isNotEmpty ? s.name : 'DHHShop';
    _phoneCtrl.text = s.phone.isNotEmpty ? s.phone : '088 697 6868';
    _addressCtrl.text = s.address.isNotEmpty
        ? s.address
        : '83–85 Thái Hà, Trung Liệt, Đống Đa, Hà Nội';
    _hoursCtrl.text = s.openingHours.isNotEmpty
        ? s.openingHours
        : '08:00 – 20:00 (Hằng ngày)';
    _introCtrl.text = s.aboutIntro.isNotEmpty
        ? s.aboutIntro
        : 'DHHShop là cửa hàng điện tử gia đình tại 83–85 Thái Hà, Đống Đa, Hà Nội. '
            'Chúng tôi bán trực tiếp, không qua trung gian, nên giá và tồn kho luôn là số thật.';
    _commitmentsCtrl.text = s.commitments.isNotEmpty
        ? s.commitments.join('\n')
        : 'Hàng chính hãng, có tem bảo hành — kiểm tra tem trước khi nhận\n'
            'Giá và số tồn hiển thị đúng kho, cập nhật ngay khi có người đặt\n'
            'Báo giá rõ ràng trước khi thanh toán, không phí ẩn phát sinh\n'
            'Đổi trả trong 7 ngày nếu hàng lỗi, không cần lý do đặc biệt';
    _footerDescCtrl.text = s.footerDescription;
    _footerBadgeCtrl.text = s.footerBadge;
    _showMap = s.showMap;
    _mapNoteCtrl.text = s.mapNote;
    _copyrightCtrl.text = s.copyright.isNotEmpty
        ? s.copyright
        : '© 2026 ${s.name.isNotEmpty ? s.name : 'DHHShop'}';
    _initialized = true;
  }

  Future<void> _save(StoreSettings current) async {
    if (!_formKey.currentState!.validate()) return;
    final commitments = _commitmentsCtrl.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    setState(() => _saving = true);
    try {
      await runAdminActorAction<void>(
        ref: ref,
        context: context,
        errorPrefix: 'Lỗi cập nhật',
        successMessage: 'Đã lưu thông tin cửa hàng & cấu hình Footer thành công!',
        action: (uid, email) =>
            ref.read(adminRepositoryProvider).updateStoreSettings(
                  name: _nameCtrl.text.trim(),
                  phone: _phoneCtrl.text.trim(),
                  address: _addressCtrl.text.trim(),
                  openingHours: _hoursCtrl.text.trim(),
                  deliveryFeeFlat: current.deliveryFeeFlat,
                  bankBin: current.bankBin,
                  bankAccountNo: current.bankAccountNo,
                  bankAccountName: current.bankAccountName,
                  aboutIntro: _introCtrl.text.trim(),
                  commitments: commitments,
                  footerDescription: _footerDescCtrl.text.trim(),
                  footerBadge: _footerBadgeCtrl.text.trim(),
                  showMap: _showMap,
                  mapNote: _mapNoteCtrl.text.trim(),
                  copyright: _copyrightCtrl.text.trim(),
                  adminUid: uid,
                  adminEmail: email,
                  reason: 'Admin cập nhật thông tin cửa hàng & cấu hình Footer',
                ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    String? helper,
    IconData? icon,
    int maxLines = 1,
    bool requiredField = false,
    String? requiredMsg,
    bool isDense = false,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        border: const OutlineInputBorder(),
        prefixIcon: icon != null ? Icon(icon) : null,
        alignLabelWithHint: maxLines > 1,
        isDense: isDense,
      ),
      validator: requiredField
          ? (v) => v == null || v.trim().isEmpty ? requiredMsg : null
          : null,
    );
  }

  Widget _sectionHeader(IconData icon, String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.brand600),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(subtitle,
            style: const TextStyle(fontSize: 13, color: AppColors.ink3)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(adminSettingsStreamProvider);
    final isCompact = MediaQuery.of(context).size.width < 640;

    return settingsAsync.when(
      loading: () => const Center(
        child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text('Lỗi tải cấu hình: $e',
              style: const TextStyle(color: AppColors.err)),
        ),
      ),
      data: (settings) {
        _populate(settings);
        return Container(
          padding: EdgeInsets.all(isCompact ? 16 : 24),
          decoration: adminCardDecoration(radius: 12),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeader(
                  Icons.storefront_rounded,
                  'Biên tập thông tin Giới thiệu & Cam kết hiển thị cho khách',
                  'Nội dung tại đây sẽ được đồng bộ ngay lập tức lên trang Giới thiệu (/info/about) và chân trang (Footer) của toàn bộ khách hàng trên Web và Mobile.',
                ),
                const SizedBox(height: 20),
                adminResponsiveRow(
                  isCompact: isCompact,
                  spacing: 16,
                  children: [
                    _field(
                      controller: _nameCtrl,
                      label: 'Tên cửa hàng *',
                      icon: Icons.business_outlined,
                      requiredField: true,
                      requiredMsg: 'Vui lòng nhập tên cửa hàng',
                    ),
                    _field(
                      controller: _phoneCtrl,
                      label: 'Hotline tiếp nhận & tư vấn',
                      hint: 'Ví dụ: 088 697 6868',
                      helper: 'Để trống nếu muốn ẩn số hotline ở Footer.',
                      icon: Icons.phone_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                adminResponsiveRow(
                  isCompact: isCompact,
                  spacing: 16,
                  children: [
                    _field(
                      controller: _addressCtrl,
                      label: 'Địa chỉ cửa hàng',
                      hint: 'Ví dụ: 83–85 Thái Hà, Đống Đa, Hà Nội',
                      helper: 'Để trống nếu muốn ẩn địa chỉ ở Footer.',
                      icon: Icons.place_outlined,
                    ),
                    _field(
                      controller: _hoursCtrl,
                      label: 'Giờ mở cửa / làm việc',
                      hint: 'Ví dụ: 08:00 – 20:00 (Hằng ngày)',
                      helper: 'Để trống nếu muốn ẩn giờ làm việc ở Footer.',
                      icon: Icons.schedule_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _field(
                  controller: _introCtrl,
                  maxLines: 3,
                  label: 'Dẫn nhập giới thiệu DHHShop (Intro Lead)',
                  hint:
                      'DHHShop là cửa hàng điện tử gia đình tại 83–85 Thái Hà...',
                ),
                const SizedBox(height: 16),
                _field(
                  controller: _commitmentsCtrl,
                  maxLines: 5,
                  label:
                      'Danh sách Cam kết của DHHShop (Mỗi dòng một cam kết)',
                  hint:
                      'Hàng chính hãng, có tem bảo hành\nGiá và số tồn hiển thị đúng kho\nĐổi trả trong 7 ngày nếu lỗi',
                ),
                const SizedBox(height: 24),
                const Divider(height: 1, color: AppColors.line),
                const SizedBox(height: 24),
                _sectionHeader(
                  Icons.dashboard_customize_outlined,
                  'Tùy chỉnh thông tin Chân trang (Footer)',
                  'Quản trị viên có toàn quyền chỉnh sửa hoặc để trống để ẩn bất kỳ dòng thông tin nào ở Footer trên toàn trang web.',
                ),
                const SizedBox(height: 16),
                _field(
                  controller: _footerDescCtrl,
                  maxLines: 2,
                  label: 'Mô tả ngắn chân trang (Cột 1 - Dưới logo)',
                  hint: 'Ví dụ: Cửa hàng điện tử gia đình, phân phối chính hãng.',
                  helper:
                      'Hiển thị dưới logo DHHShop tại chân trang. Có thể xoá trống nếu không muốn hiện.',
                ),
                const SizedBox(height: 16),
                _field(
                  controller: _footerBadgeCtrl,
                  label: 'Dòng cam kết chân trang (Cột 4 - Thông tin cửa hàng)',
                  hint: 'Ví dụ: 🛡 Hàng chính hãng · tem bảo hành',
                  helper:
                      'Dòng cam kết ở cột Thông tin cửa hàng. Xoá trống để ẩn dòng này.',
                  icon: Icons.verified_outlined,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: adminCardDecoration(
                    color: const Color(0xFFF8FAFC),
                    radius: 8,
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
                          style: TextStyle(fontSize: 12.5, color: AppColors.ink3),
                        ),
                        value: _showMap,
                        activeThumbColor: AppColors.ok,
                        onChanged: (val) => setState(() => _showMap = val),
                      ),
                      if (_showMap) ...[
                        const SizedBox(height: 12),
                        _field(
                          controller: _mapNoteCtrl,
                          label: 'Ghi chú dưới khung bản đồ',
                          hint: 'Ví dụ: Bản đồ sẽ được cập nhật.',
                          helper: 'Để trống nếu không muốn hiển thị dòng chú thích này.',
                          icon: Icons.map_outlined,
                          isDense: true,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _field(
                  controller: _copyrightCtrl,
                  label: 'Dòng bản quyền chân trang (Thanh đáy Copyright)',
                  hint: 'Ví dụ: © 2026 DHHShop',
                  helper:
                      'Hiển thị ở thanh xám đáy cùng trang web. Mặc định: © 2026 DHHShop.',
                  icon: Icons.copyright_rounded,
                ),
                const SizedBox(height: 24),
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
