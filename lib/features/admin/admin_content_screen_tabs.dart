part of 'admin_content_screen.dart';

// ═════════════════════════════════════════════════════════════════════════════
// SECTION 2: BIÊN TẬP NỘI DUNG GIỚI THIỆU & CAM KẾT + LIVE FOOTER PREVIEW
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

  void _refreshPreview() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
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
      c.addListener(_refreshPreview);
    }
  }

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
      c.removeListener(_refreshPreview);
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
      decoration: adminInputDecoration(
        label: label,
        hint: hint,
        helperText: helper,
        prefixIcon: icon != null ? Icon(icon) : null,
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
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: AppColors.navyPrimary, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildLiveBrowserPreview() {
    final storeName =
        _nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim() : 'DHHShop';
    final desc = _footerDescCtrl.text.trim().isNotEmpty
        ? _footerDescCtrl.text.trim()
        : 'Cửa hàng điện tử gia đình, sản phẩm chính hãng.';
    final phone = _phoneCtrl.text.trim();
    final address = _addressCtrl.text.trim();
    final hours = _hoursCtrl.text.trim();
    final badge = _footerBadgeCtrl.text.trim();
    final mapNote = _mapNoteCtrl.text.trim();
    final copyright = _copyrightCtrl.text.trim().isNotEmpty
        ? _copyrightCtrl.text.trim()
        : '© 2026 $storeName';
    final commitments = _commitmentsCtrl.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(3)
        .toList();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: adminCardDecoration(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.surfaceLow,
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                for (final c in [
                  const Color(0xFFEF4444),
                  const Color(0xFFF59E0B),
                  const Color(0xFF10B981),
                ]) ...[
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Text(
                      'https://dhhshop.vn/info/about',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.outline,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                adminPillBadge(
                  'Live Preview',
                  fg: AppColors.emerald,
                  bg: AppColors.emeraldBg,
                  borderColor: Colors.transparent,
                  fontSize: 10.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Giới thiệu $storeName',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _introCtrl.text.trim().isNotEmpty
                      ? _introCtrl.text.trim()
                      : 'Chưa có nội dung dẫn nhập.',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                if (commitments.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final c in commitments)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: AppColors.emerald,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              c,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          Container(
            color: AppColors.surfaceLow,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: const Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  '✓ Chính hãng 100%',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
                Text(
                  '⚡ Giao 24h',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.flame,
                  ),
                ),
                Text(
                  '↺ Đổi trả 7 ngày',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.emerald,
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navyPrimary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'DHHSHOP',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        storeName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),
                const Text(
                  'Thông tin cửa hàng',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                if (address.isNotEmpty)
                  Text(
                    address,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                if (phone.isNotEmpty)
                  Text(
                    phone,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                if (hours.isNotEmpty)
                  Text(
                    hours,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                if (badge.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    badge,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                ],
                if (_showMap) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '📍 Vị trí cửa hàng',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        if (mapNote.isNotEmpty)
                          Text(
                            mapNote,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.outline,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Text(
                  copyright,
                  style: const TextStyle(fontSize: 11, color: AppColors.outline),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(adminSettingsStreamProvider);
    final isCompact = MediaQuery.of(context).size.width < 640;

    return settingsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(color: AppColors.navyPrimary),
        ),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Lỗi tải cấu hình: $e',
            style: const TextStyle(color: AppColors.crimson),
          ),
        ),
      ),
      data: (settings) {
        _populate(settings);

        final editorCard = Container(
          padding: EdgeInsets.all(isCompact ? 16 : 24),
          decoration: adminCardDecoration(radius: 14),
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
                    color: AppColors.surfaceLow,
                    radius: 10,
                    shadow: false,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Hiển thị ô vị trí/bản đồ cửa hàng ở Footer',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.onSurface,
                          ),
                        ),
                        subtitle: const Text(
                          'Bật để hiển thị khung sơ đồ vị trí cửa hàng tại cột Thông tin cửa hàng.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        value: _showMap,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.navyPrimary,
                        onChanged: (val) => setState(() => _showMap = val),
                      ),
                      if (_showMap) ...[
                        const SizedBox(height: 12),
                        _field(
                          controller: _mapNoteCtrl,
                          label: 'Ghi chú dưới khung bản đồ',
                          hint: 'Ví dụ: Bản đồ sẽ được cập nhật.',
                          helper:
                              'Để trống nếu không muốn hiển thị dòng chú thích này.',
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
                      'Hiển thị ở thanh đáy cùng trang web. Mặc định: © 2026 DHHShop.',
                  icon: Icons.copyright_rounded,
                ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    style: adminPrimaryButtonStyle(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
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
                    label: Text(
                      _saving
                          ? 'Đang lưu nội dung...'
                          : 'Lưu Cập Nhật Nội Dung',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        return LayoutBuilder(
          builder: (_, constraints) {
            if (constraints.maxWidth < 1080) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  editorCard,
                  const SizedBox(height: 18),
                  _buildLiveBrowserPreview(),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: editorCard),
                const SizedBox(width: 20),
                Expanded(flex: 5, child: _buildLiveBrowserPreview()),
              ],
            );
          },
        );
      },
    );
  }
}
